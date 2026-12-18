import MiddleCCore
import SwiftUI

/// A section's lessons: a list, each opening the lesson player.
struct LessonsView: View {
    let section: String
    let lessons: [Lesson]
    @Environment(LessonStore.self) private var store
    @State private var path: [String] = []

    var body: some View {
        NavigationStack(path: $path) {
            List(Array(lessons.enumerated()), id: \.element.id) { index, lesson in
                NavigationLink(value: lesson.id) {
                    LessonRow(number: index + 1, lesson: lesson, progress: store.progress)
                }
            }
            .navigationDestination(for: String.self) { id in
                if let lesson = lessons.first(where: { $0.id == id }) {
                    LessonPlayerView(lesson: lesson)
                }
            }
            .navigationTitle("Lessons")
            .navigationSubtitle(section)
        }
    }
}

private struct LessonRow: View {
    let number: Int
    let lesson: Lesson
    let progress: LessonProgress

    var body: some View {
        HStack(spacing: 12) {
            ZStack {
                if progress.completed.contains(lesson.id) {
                    Image(systemName: "checkmark.circle.fill").foregroundStyle(.green)
                } else {
                    Image(systemName: "\(number).circle").foregroundStyle(.secondary)
                }
            }
            .font(.title2)
            .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text(lesson.title).font(.headline)
                Text(lesson.summary).foregroundStyle(.secondary)
            }
            Spacer()
            if let step = progress.resumeStep[lesson.id] {
                Text("Step \(step + 1) of \(lesson.steps.count)").font(.callout).foregroundStyle(.secondary)
            }
        }
        .padding(.vertical, 6)
        .accessibilityElement(children: .combine)
        .accessibilityValue(progress.completed.contains(lesson.id) ? "Completed" : "")
    }
}

/// One lesson, a step at a time: text, the staff, a task if there is one, Back and Next.
struct LessonPlayerView: View {
    let lesson: Lesson
    @Environment(LessonStore.self) private var store
    @Environment(SoundController.self) private var sound
    @Environment(\.dismiss) private var dismiss

    @State private var index = 0
    @State private var solved = false
    @State private var feedback: Feedback?
    @State private var loaded = false

    private enum Feedback: Equatable {
        case right
        case wrong(String)
    }

    private var step: LessonStep { lesson.steps[index] }
    private var isLast: Bool { index == lesson.steps.count - 1 }
    private var canContinue: Bool { step.task == nil || solved }

    var body: some View {
        VStack(spacing: 0) {
            ProgressView(value: Double(index + 1), total: Double(lesson.steps.count))
                .progressViewStyle(.linear)
                .padding(.horizontal, 24)
                .padding(.top, 16)
                .accessibilityLabel("Step \(index + 1) of \(lesson.steps.count)")

            Text(Self.markdown(step.text))
                .font(.title2)
                .multilineTextAlignment(.center)
                .frame(maxWidth: 620)
                .frame(minHeight: 110)
                .padding(.horizontal, 24)
                .id(index)
                .transition(.opacity)

            if let staff = step.staff {
                LessonStaffView(illustration: staff, mark: mark, onClick: clickHandler)
                    .frame(maxWidth: 760, maxHeight: 300)
                    .padding(.horizontal, 24)
            } else {
                Spacer()
            }

            footer
                .frame(height: 44)
                .padding(.vertical, 8)

            Divider()
            HStack {
                Button("Back", systemImage: "chevron.left") { go(to: index - 1) }
                    .keyboardShortcut(.leftArrow, modifiers: [])
                    .disabled(index == 0)
                Spacer()
                Text("\(index + 1) of \(lesson.steps.count)").foregroundStyle(.secondary).monospacedDigit()
                Spacer()
                if isLast {
                    Button("Done") { finish() }
                        .keyboardShortcut(.defaultAction)
                } else {
                    Button { go(to: index + 1) } label: {
                        Label("Next", systemImage: "chevron.right").labelStyle(.titleAndIcon)
                    }
                    .keyboardShortcut(.rightArrow, modifiers: [])
                    .disabled(!canContinue)
                    .help(canContinue ? "Next step (→)" : "Complete the task first")
                }
            }
            .controlSize(.large)
            .padding(16)
        }
        .navigationTitle(lesson.title)
        .animation(.easeOut(duration: 0.2), value: index)
        .onAppear {
            guard !loaded else { return }
            loaded = true
            index = store.progress.startStep(for: lesson)
        }
    }

    @ViewBuilder
    private var footer: some View {
        if let feedback {
            switch feedback {
            case .right:
                Label("Right!", systemImage: "checkmark.circle.fill").foregroundStyle(.green).font(.title3)
            case .wrong(let text):
                Label(text, systemImage: "xmark.circle.fill").foregroundStyle(.red).font(.title3)
            }
        } else if step.task != nil {
            Text("Click on the staff").foregroundStyle(.tertiary).font(.title3)
        } else if let notes = step.staff?.sound, !notes.isEmpty {
            Button("Listen", systemImage: "speaker.wave.2") { listen(notes) }
                .disabled(sound.isSilent)
                .help(sound.isSilent ? "Sound is off (Settings → Sound)" : "Play these notes")
        }
    }

    private var clickHandler: ((Int) -> Void)? {
        guard step.task != nil else { return nil }
        return { position in click(position) }
    }

    private var mark: (position: Int, color: Color)? {
        guard case .clickStaff(let target) = step.task else { return nil }
        switch feedback {
        case .right: return (target, .green)
        default: return nil
        }
    }

    private func click(_ position: Int) {
        guard let task = step.task, !solved else { return }
        if task.isSolved(byClicking: position) {
            solved = true
            feedback = .right
            AccessibilityNotification.Announcement("Right").post()
        } else {
            let text = "That's the \(StaffPositionName.name(of: position)). Try again."
            feedback = .wrong(text)
            AccessibilityNotification.Announcement(text).post()
        }
    }

    private func go(to newIndex: Int) {
        guard lesson.steps.indices.contains(newIndex) else { return }
        if newIndex > index && !canContinue { return }
        index = newIndex
        solved = false
        feedback = nil
        store.reached(step: newIndex, of: lesson)
    }

    private func finish() {
        store.complete(lesson)
        dismiss()
    }

    private func listen(_ notes: [Int]) {
        for (i, note) in notes.enumerated() {
            sound.play(UInt8(note), after: .milliseconds(380 * i))
        }
    }

    /// Lesson text uses **bold** for the terms being introduced.
    static func markdown(_ text: String) -> AttributedString {
        (try? AttributedString(markdown: text)) ?? AttributedString(text)
    }
}
