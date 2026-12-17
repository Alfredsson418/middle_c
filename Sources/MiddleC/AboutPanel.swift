import AppKit

/// The standard macOS About panel (app icon, name, version, copyright from Info.plist), with credits added.
@MainActor
enum AboutPanel {
    static func show() {
        let info = Bundle.main.infoDictionary ?? [:]
        let version = info["CFBundleShortVersionString"] as? String ?? "–"
        let build = info["CFBundleVersion"] as? String ?? "–"

        NSApp.orderFrontStandardAboutPanel(options: [
            .applicationName: "Middle C",
            .applicationVersion: version,
            .version: "Build \(build)",
            .credits: credits,
        ])
        NSApp.activate()
    }

    private static var credits: NSAttributedString {
        let paragraph = NSMutableParagraphStyle()
        paragraph.alignment = .center
        paragraph.paragraphSpacing = 6
        let body: [NSAttributedString.Key: Any] = [
            .font: NSFont.systemFont(ofSize: NSFont.smallSystemFontSize),
            .foregroundColor: NSColor.labelColor,
            .paragraphStyle: paragraph,
        ]
        let secondary = body.merging([.foregroundColor: NSColor.secondaryLabelColor]) { $1 }

        let text = NSMutableAttributedString()
        text.append(NSAttributedString(string: "Practise reading notes on the piano: play what you see with a MIDI keyboard, Musical Typing or the on-screen piano.\n", attributes: body))
        text.append(NSAttributedString(string: "Notation drawn with Apple Symbols. Built-in sound from the macOS General MIDI bank.\n", attributes: secondary))
        let license = NSMutableAttributedString(string: "Free software under the GNU General Public License v3.0", attributes: secondary)
        license.addAttribute(.link, value: URL(string: "https://www.gnu.org/licenses/gpl-3.0.html")!,
                             range: NSRange(location: 0, length: license.length))
        text.append(license)
        return text
    }
}
