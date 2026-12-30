import MiddleCCore
import SwiftUI

/// The learning paths to choose from, then the chosen one: what's next, and its stages. Lessons and practice open on top.
struct PathView: View {
    /// Opens another page.
    let open: (SidebarItem) -> Void
    @Environment(PathController.self) private var path
    @Environment(LessonStore.self) private var lessons

    private var next: PathStep? {
        path.progress.next(in: path.chosen.stages, lessons: lessons.progress.completed)
    }

    var body: some View {
        @Bindable var path = path
        NavigationStack(path: $path.route) {
            Form {
                Section {
                    PathChooser()
                        .listRowInsets(EdgeInsets())
                        .listRowBackground(Color.clear)
                }
                PathNextSection(step: next, open: open)
                Section(path.chosen.title) {
                    ForEach(path.chosen.stages) { stage in
                        PathStageRow(stage: stage, isNext: next?.stage == stage.id, open: open)
                    }
                }
            }
            .formStyle(.grouped)
            .navigationTitle("Learning Path")
            .navigationSubtitle(summary)
            .navigationDestination(for: PathStep.self) { step in
                if let stage = LearningPath.stage(id: step.stage) {
                    switch step {
                    case .lesson(let id, _):
                        if let lesson = Self.lesson(id) {
                            LessonPlayerView(lesson: lesson) { path.open(.practice(stage: stage.id)) }
                        }
                    case .practice: PathPracticeView(stage: stage)
                    }
                }
            }
            // Practice in the modes counts too.
            .onAppear { path.update() }
        }
        .goesOnWithMiddleC { _ in
            // Under a stage's practice the key is an answer.
            guard path.route.isEmpty, let next else { return false }
            path.open(next)
            return true
        }
    }

    private var summary: String {
        let stages = path.chosen.stages
        let done = stages.count { path.progress.isDone($0, lessons: lessons.progress.completed) }
        return "\(path.chosen.title): \(done) of \(stages.count) stages done"
    }

    static func lesson(_ id: String) -> Lesson? {
        PracticeMode.all.lazy.flatMap(\.lessons).first { $0.id == id }
    }
}

/// A card per path, with how much of it is done. The chosen one is outlined.
private struct PathChooser: View {
    @Environment(PathController.self) private var path
    @Environment(LessonStore.self) private var lessons

    var body: some View {
        PageGrid(columns: .count(2), spacing: 12) {
            ForEach(LearningPath.all) { card($0) }
        }
    }

    private func card(_ learningPath: LearningPath) -> some View {
        let isChosen = learningPath.id == path.chosen.id
        let percent = path.percent(of: learningPath, lessons: lessons.progress.completed)
        let shape = RoundedRectangle(cornerRadius: 10)
        return Button { path.choose(learningPath) } label: {
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Text(learningPath.title).font(.headline)
                    Spacer()
                    if percent == 100 { Image(systemName: "checkmark.circle.fill").foregroundStyle(.green) }
                    Text((Double(percent) / 100).formatted(.percent)).monospacedDigit().foregroundStyle(.secondary)
                }
                Text(learningPath.summary)
                    .font(.callout)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.leading)
                    .lineLimit(2, reservesSpace: true)
                ProgressView(value: Double(percent), total: 100)
            }
            .padding(12)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(isChosen ? AnyShapeStyle(.tint.opacity(0.12)) : AnyShapeStyle(.quinary), in: shape)
            .overlay { if isChosen { shape.strokeBorder(.tint, lineWidth: 2) } }
            .contentShape(shape)
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(learningPath.title)
        .accessibilityValue("\(percent) percent done")
        .accessibilityHint(learningPath.summary)
        .accessibilityAddTraits(isChosen ? [.isButton, .isSelected] : .isButton)
    }
}

/// The one thing to do now.
private struct PathNextSection: View {
    let step: PathStep?
    let open: (SidebarItem) -> Void
    @Environment(PathController.self) private var path

    var body: some View {
        Section {
            if let step, let stage = LearningPath.stage(id: step.stage) {
                HStack(spacing: 14) {
                    VStack(alignment: .leading, spacing: 3) {
                        Text("Next: \(title(step, stage))").font(.title3.weight(.semibold))
                        Text(detail(step, stage)).foregroundStyle(.secondary)
                    }
                    Spacer()
                    MiddleCHint()
                    Button("Continue") { path.open(step) }
                        .buttonStyle(.borderedProminent)
                        .controlSize(.large)
                        .keyboardShortcut(.defaultAction)
                }
                .padding(.vertical, 6)
            } else {
                HStack(spacing: 14) {
                    Label {
                        Text("\(path.chosen.title) is done. Choose another path, or go on in Endless, where there’s always a next step.")
                    } icon: {
                        Image(systemName: "checkmark.circle.fill").foregroundStyle(.green)
                    }
                    Spacer()
                    Button("Open Endless", systemImage: "infinity") { open(.mode(EndlessSettings.mode, .practice)) }
                        .controlSize(.large)
                }
                .padding(.vertical, 6)
            }
        }
    }

    private func title(_ step: PathStep, _ stage: PathStage) -> String {
        switch step {
        case .lesson(let id, _): PathView.lesson(id)?.title ?? stage.title
        case .practice: stage.practice.title
        }
    }

    private func detail(_ step: PathStep, _ stage: PathStage) -> String {
        switch step {
        case .lesson: "Lesson in “\(stage.title)”"
        case .practice: "Practice in “\(stage.title)”"
        }
    }
}

/// A stage that folds out to its lessons and practice. The one that's next starts open.
private struct PathStageRow: View {
    let stage: PathStage
    let isNext: Bool
    let open: (SidebarItem) -> Void
    @Environment(PathController.self) private var path
    @Environment(SongController.self) private var songs
    @Environment(LessonStore.self) private var lessons
    /// Nil until the player folds it in or out.
    @State private var isOpen: Bool?

    private var isDone: Bool { path.progress.isDone(stage, lessons: lessons.progress.completed) }
    private var isKnown: Bool { path.progress.known.contains(stage.id) }

    var body: some View {
        DisclosureGroup(isExpanded: Binding { isOpen ?? isNext } set: { isOpen = $0 }) {
            Group {
                ForEach(stage.lessons, id: \.self) { id in
                    if let lesson = PathView.lesson(id) { lessonRow(lesson) }
                }
                practiceRow
                ForEach(stage.songs, id: \.self) { id in
                    if let song = IncludedSong.all.first(where: { $0.id == id }) { songRow(song) }
                }
            }
            .padding(.leading, 36)
            HStack {
                Spacer()
                Button(isKnown ? "I Don’t Know This Yet" : "I Already Know This") { path.setKnown(!isKnown, stage) }
                    .buttonStyle(.link)
                    // Nothing to skip once it's really done.
                    .disabled(isDone && !isKnown)
            }
        } label: {
            HStack(spacing: 10) {
                PathMark(isDone: isDone)
                Text(stage.title).fontWeight(isNext ? .semibold : .regular)
                Spacer()
                Text(status).foregroundStyle(.secondary)
            }
            .accessibilityElement(children: .combine)
            .accessibilityValue(isDone ? "Done" : status)
        }
    }

    private var status: String {
        if isKnown { return "Marked as known" }
        if isDone { return "Done" }
        let started = lessons.progress.completed.contains { stage.lessons.contains($0) } || path.goal(of: stage).known > 0
        return isNext ? "Next" : started ? "Started" : ""
    }

    private func lessonRow(_ lesson: Lesson) -> some View {
        let isCompleted = lessons.progress.completed.contains(lesson.id)
        return HStack(spacing: 10) {
            PathMark(isDone: isCompleted)
            VStack(alignment: .leading, spacing: 1) {
                Text(lesson.title)
                Text(lesson.summary).font(.callout).foregroundStyle(.secondary)
            }
            Spacer()
            if let step = lessons.progress.resumeStep[lesson.id] {
                Text("Step \(step + 1) of \(lesson.steps.count)").font(.callout).foregroundStyle(.secondary)
            }
            Button(isCompleted ? "Read Again" : "Open") { path.open(.lesson(lesson.id, stage: stage.id)) }
                .accessibilityLabel("\(isCompleted ? "Read again" : "Open"): \(lesson.title)")
        }
    }

    /// A suggestion that isn't part of the goal, so it has no mark to fill.
    private func songRow(_ song: IncludedSong) -> some View {
        HStack(spacing: 10) {
            Image(systemName: "music.pages").foregroundStyle(.secondary).accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 1) {
                Text(song.title)
                Text("A piece to try: \(song.composer), \(song.level.title.lowercased())").font(.callout).foregroundStyle(.secondary)
            }
            Spacer()
            Button("Open Song") {
                guard let item = SongLibrary.included.lazy.flatMap(\.items).first(where: { $0.id == song.id }) else { return }
                songs.open(item)
                open(.songs)
            }
            .accessibilityLabel("Open song: \(song.title)")
        }
    }

    private var practiceRow: some View {
        let goal = path.goal(of: stage)
        let isReached = goal.isReached || path.progress.reached.contains(stage.id)
        return HStack(spacing: 10) {
            PathMark(isDone: isReached)
            VStack(alignment: .leading, spacing: 1) {
                Text(stage.practice.title)
                Text("\(PracticeMode.title(of: stage.practice.mode)): \(PathGoalText.text(goal, isReached: isReached))")
                    .font(.callout).foregroundStyle(.secondary)
            }
            Spacer()
            Button("Practise") { path.open(.practice(stage: stage.id)) }
                .accessibilityLabel("Practise: \(stage.practice.title)")
        }
    }
}

private struct PathMark: View {
    let isDone: Bool

    var body: some View {
        Image(systemName: isDone ? "checkmark.circle.fill" : "circle")
            .foregroundStyle(isDone ? AnyShapeStyle(.green) : AnyShapeStyle(.tertiary))
            .accessibilityLabel(isDone ? "Done" : "Not done")
    }
}

enum PathGoalText {
    static func text(_ goal: PathGoal, isReached: Bool) -> String {
        isReached ? "goal reached, \(goal.known) of \(goal.total) known" : "\(goal.known) of \(goal.needed) known"
    }
}

/// A mode's own practice screen on a stage's setup.
struct PathPracticeScreen: View {
    /// Tells one setup from the next.
    let id: String
    let practice: PathPractice
    @Environment(PathController.self) private var path
    @Environment(SettingsStore.self) private var settings
    @Environment(StatsController.self) private var stats
    @State private var isReady = false

    init(stage: PathStage) {
        id = stage.id
        practice = stage.practice
    }

    /// Practice that isn't a stage's: a part of a warm-up.
    init(id: String, practice: PathPractice) {
        self.id = id
        self.practice = practice
    }

    var body: some View {
        Group {
            // Only once the settings are in place, so the first question fits them.
            if isReady, let mode = PracticeMode.mode(id: practice.mode) {
                mode.practice?().practising(on: path)
            } else {
                Color.clear
            }
        }
        .onAppear {
            path.setUp(practice)
            isReady = true
        }
        // When one stage's practice replaces another's, nothing appears anew.
        .onChange(of: id) { path.setUp(practice) }
        .onDisappear { isReady = false }
        .onChange(of: settings.value) { path.setUp(practice) }
        .onChange(of: path.practiceSettings.value) { path.keepPersonalSettings() }
        .onChange(of: practice.progress(in: stats.book)) { path.update() }
    }
}

/// A stage's practice opened from the path, under a bar with the goal.
private struct PathPracticeView: View {
    let stage: PathStage
    @Environment(PathController.self) private var path

    var body: some View {
        PathPracticeScreen(stage: stage)
            .safeAreaInset(edge: .top, spacing: 0) { bar }
    }

    private var bar: some View {
        let goal = path.goal(of: stage)
        let isReached = goal.isReached || path.progress.reached.contains(stage.id)
        return VStack(spacing: 0) {
            HStack(spacing: 12) {
                Text(stage.practice.title).font(.headline)
                if isReached {
                    Label {
                        Text("Goal reached").foregroundStyle(.secondary)
                    } icon: {
                        Image(systemName: "checkmark.circle.fill").foregroundStyle(.green)
                    }
                } else {
                    ProgressView(value: Double(min(goal.known, goal.needed)), total: Double(goal.needed))
                        .frame(maxWidth: 160)
                        .accessibilityHidden(true)
                    Text(PathGoalText.text(goal, isReached: false))
                        .monospacedDigit()
                        .foregroundStyle(.secondary)
                        .help("Something is known once you’ve got it right at least \(PathGoal.correct) times and it’s Solid in Statistics.")
                }
                Spacer(minLength: 12)
                if isReached {
                    Button("Continue Path") { path.route = [] }.buttonStyle(.borderedProminent)
                }
            }
            .lineLimit(1)
            .padding(.horizontal, 16)
            .padding(.vertical, 8)
            Divider()
        }
        .background(.bar)
        .onChange(of: isReached) { _, isReached in
            if isReached { AccessibilityNotification.Announcement("Goal reached").post() }
        }
    }
}
