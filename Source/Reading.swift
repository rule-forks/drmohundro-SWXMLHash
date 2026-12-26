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

extension Reading {
    /// Whether a part of a name is a name of its own: not empty and without a colon.
    private static func isName(_ part: String) -> Bool {
        !part.isEmpty && !part.utf8.contains(UInt8(ascii: ":"))
    }

    private static func startsName(_ character: Character) -> Bool {
        character.isLetter || character == "_"
    }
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

        var prefixes: [Set<String>] = [["xml"]]
        var namespaceFault: ParsingError?

        do throws(W3C.XML.Parse.Error) {
            while let event = try reader.next() {
                switch event {
                case .start(let name, let attributes, let namespaces):
                    var declared = prefixes.last ?? []
                    var values: [String: String] = [:]
                    var isFaulty = false
                    for namespace in namespaces {
                        // A prefix cannot be declared as no namespace: the declaration is a fault and is left out.
                        if let prefix = namespace.prefix, namespace.uri == nil, isName(prefix) {
                            declared.remove(prefix)
                            isFaulty = true
                            continue
                        }
                        if let prefix = namespace.prefix {
                            declared.insert(prefix)
                        }
                        // "xmlns:", "xmlns::p" and "xmlns:p:" declare no prefix: they stay attributes also where namespaces are processed.
                        if !processingNamespaces || namespace.prefix.map(isName) == false {
                            let key = namespace.prefix.map { "xmlns:" + $0 } ?? "xmlns"
                            values[key] = namespace.uri?.description ?? ""
                        }
                    }
                    for attribute in attributes {
                        values[attribute.name.qualified] = attribute.value
                    }
                    let names = attributes.map(\.name) + [name]
                    let isQualified = names.allSatisfy { isName($0.local) && $0.prefix.map(isName) != false }
                    let isDeclared = names.compactMap(\.prefix).allSatisfy(declared.contains)
                    if isFaulty || !isQualified || !isDeclared
                        || namespaces.contains(where: { $0.prefix.map(isName) == false }),
                        namespaceFault == nil
                    {
                        namespaceFault = ParsingError(reader.position)
                    }
                    prefixes.append(declared)
                    // A name is split only where one name without a colon follows the colon; else it is given as written.
                    let isSplit =
                        processingNamespaces && name.prefix != "" && isName(name.local) && name.local.first.map(startsName) == true
                    handle(.start(name: isSplit ? name.local : name.qualified, attributes: values))

                case .end:
                    prefixes.removeLast()
                    handle(.end)

                case .text(let text), .cdata(let text):
                    handle(.text(text))

                case .instruction(let instruction):
                    // Namespaces in XML allows no colon in a processing instruction's target.
                    if !isName(instruction.target), namespaceFault == nil {
                        namespaceFault = ParsingError(reader.position)
                    }

                case .declaration, .doctype, .comment:
                    break
                }
            }
        } catch {
            return ParsingError(error.position)
        }
        return namespaceFault
    }
}
