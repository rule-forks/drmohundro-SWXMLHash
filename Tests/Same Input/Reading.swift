import Foundation
import SWXMLHash

// The line and column of a ParsingError are not compared: Foundation gives the original 0 and 0 on Linux.
struct Fault: Error {}

enum Reading {
    static func read(_ data: Data, _ configure: (XMLHashOptions) -> Void = { _ in }) throws -> String {
        let indexer = XMLHash.config { options in
            configure(options)
        }.parse(data)
        let checked = XMLHash.config { options in
            configure(options)
            options.detectParsingErrors = true
        }.parse(data)

        var items: [String] = []
        for child in indexer.children { describe(child.element, at: 0, into: &items) }
        if case .parsingError = checked { throw Refusal(given: items, error: Fault()) }
        return items.joined(separator: "|")
    }

    // One item for each element and text, in the document's order, each with its depth: what was read before a fault is
    // then the start of what a reader that reads on gives.
    static func describe(_ element: SWXMLHash.XMLElement?, at depth: Int, into items: inout [String]) {
        guard let element else { return }
        let attributes = element.allAttributes.values.map { "\($0.name)=\($0.text.debugDescription)" }.sorted()
        items.append("\(depth) <\(element.name) \(attributes.joined(separator: " "))>")
        for child in element.children {
            if let child = child as? SWXMLHash.XMLElement {
                describe(child, at: depth + 1, into: &items)
            } else if let child = child as? TextElement {
                items.append("\(depth) \(child.text.debugDescription)")
            }
        }
    }

    static func lazily(_ data: Data) throws -> String {
        let indexer = XMLHash.lazy(data)
        let checked = XMLHash.config { options in
            options.detectParsingErrors = true
        }.parse(data)

        // Of a faulty document only the fault is compared: the other operations compare what was read before it.
        if case .parsingError = checked { throw Refusal(given: [], error: Fault()) }

        return ["a", "b", "item"].map { name in
            var items: [String] = []
            describe(indexer[name].element, at: 0, into: &items)
            items.append("then b")
            describe(indexer[name]["b"].element, at: 0, into: &items)
            return items.joined(separator: "|")
        }.joined(separator: ";")
    }
}
