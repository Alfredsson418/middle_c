import Foundation

/// An XML document as a tree, which suits MusicXML better than a stream: what a note means depends on what's inside it.
final class XMLNode {
    let name: String
    let attributes: [String: String]
    fileprivate(set) var children: [XMLNode] = []
    fileprivate(set) var text = ""

    fileprivate init(_ name: String, _ attributes: [String: String]) {
        self.name = name
        self.attributes = attributes
    }

    /// The first child with this name, following a path: `["pitch", "step"]`.
    subscript(_ path: String...) -> XMLNode? {
        path.reduce(self as XMLNode?) { node, name in node?.children.first { $0.name == name } }
    }

    func all(_ name: String) -> [XMLNode] { children.filter { $0.name == name } }

    var string: String { text.trimmingCharacters(in: .whitespacesAndNewlines) }
    /// Nothing in music needs more than a billion, and sums of those can't overflow.
    var int: Int? { Int(string).flatMap { abs($0.clamped(to: -2_000_000_000...2_000_000_000)) <= 1_000_000_000 ? $0 : nil } }
    /// Tempos and alterations can have decimals.
    var double: Double? { Double(string) }

    /// Nil when it isn't well-formed XML. Nothing outside the document is ever loaded.
    static func parse(_ data: Data) -> XMLNode? {
        let builder = Builder()
        let parser = XMLParser(data: data)
        parser.shouldResolveExternalEntities = false
        parser.delegate = builder
        return parser.parse() ? builder.root : nil
    }

    private final class Builder: NSObject, XMLParserDelegate {
        var root: XMLNode?
        private var open: [XMLNode] = []

        func parser(_ parser: XMLParser, didStartElement name: String, namespaceURI: String?, qualifiedName: String?,
                    attributes: [String: String]) {
            let node = XMLNode(name, attributes)
            if let parent = open.last { parent.children.append(node) } else { root = node }
            open.append(node)
        }

        func parser(_ parser: XMLParser, foundCharacters string: String) { open.last?.text += string }

        func parser(_ parser: XMLParser, didEndElement name: String, namespaceURI: String?, qualifiedName: String?) { open.removeLast() }
    }
}
