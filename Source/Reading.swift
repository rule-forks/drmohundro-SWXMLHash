import Byte
import Foundation
import Lexer
import Ordinal
import Text
import W3C_XML

/// What the parsers take from a document, read by rule.codes' XML reader.
enum Reading {
    case start(name: String, attributes: [String: String])
    case text(String)
    case end
}

extension ParsingError {
    fileprivate init(_ position: Lexer.Position) {
        self.init(line: Int(position.location.line.underlying), column: Int(bitPattern: position.location.column))
    }
}

extension Reading {

    /// Gives each item of the document to `handle`, up to its first fault, and returns that fault.
    static func read(
        _ data: Data,
        processingNamespaces: Bool,
        _ handle: (Reading) -> Void
    ) -> ParsingError? {
        var reader = W3C.XML.Reader()
        reader.append([Byte](bitPatterns: data))
        reader.finish()

        do throws(W3C.XML.Parse.Error) {
            while let event = try reader.next() {
                switch event {
                case .start(let name, let attributes, let namespaces):
                    var values: [String: String] = [:]
                    if !processingNamespaces {
                        for namespace in namespaces {
                            let key = namespace.prefix.map { "xmlns:" + $0 } ?? "xmlns"
                            values[key] = namespace.uri?.description ?? ""
                        }
                    }
                    for attribute in attributes {
                        values[attribute.name.qualified] = attribute.value
                    }
                    handle(.start(name: processingNamespaces ? name.local : name.qualified, attributes: values))

                case .end:
                    handle(.end)

                case .text(let text), .cdata(let text):
                    handle(.text(text))

                case .declaration, .doctype, .comment, .instruction:
                    break
                }
            }
        } catch {
            return ParsingError(error.position)
        }
        return nil
    }
}
