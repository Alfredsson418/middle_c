import MiddleCCore
import SwiftUI

extension View {
    /// Middle C does what this screen's Next button does, so hands can stay on the keyboard. `action` returns whether it went on;
    /// if not, the key is played as usual.
    func goesOnWithMiddleC(_ action: @escaping (NoteEvent) -> Bool) -> some View { modifier(GoesOnWithMiddleC(action: action)) }
}

private struct GoesOnWithMiddleC: ViewModifier {
    let action: (NoteEvent) -> Bool
    @Environment(InputHub.self) private var input
    @State private var owner = UUID()

    func body(content: Content) -> some View {
        content
            .onAppear { input.beginGoingOn(owner, handler: action) }
            .onDisappear { input.endGoingOn(owner) }
    }
}

/// Beside a button that middle C presses too.
struct MiddleCHint: View {
    var body: some View {
        Text("or play middle C")
            .font(.callout)
            .foregroundStyle(.tertiary)
            .accessibilityHidden(true)
    }
}
