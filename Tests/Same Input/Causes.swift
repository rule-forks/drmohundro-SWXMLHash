import Foundation

extension Document {
    static let causes: [(name: String, without: (Document) -> Document)] = [
        ("text given in pieces", { $0.replacing("&(amp|lt|gt|apos|quot|#x?[0-9A-F]+);|[^\\x00-\\x7F]", "q") }),
        ("an entity that is not declared", { $0.replacing("&(e|nbsp);", "") }),
        ("a carriage return", { $0.replacing("\r", "") }),
        ("version 1.1", { $0.replacing("version=\"1\\.1\"", "version=\"1.0\"") }),
        ("another version number", { $0.replacing("version=\"1\\.(?![01]\")[0-9]*\"", "version=\"1.0\"") }),
        ("fewer than four bytes", { $0.bytes.count < 4 ? $0.changed(to: "<a/>") : $0 }),
        ("a namespace name that is no URI", { $0.replacing("(xmlns[^=]*=\")[^\"<>]+\"", "$1urn:a\"") }),
        ("a target that begins with xm", { $0.replacing("<\\?xm(?!l[\\s?])[^\\s?<>]*", "<?pi") }),
        ("a processing instruction without data", { $0.replacing("<\\?([^\\s?<>]+)\\?>", "<?$1 d?>") }),
        ("no space after DOCTYPE", { $0.replacing("<!DOCTYPE(?=\\S)", "<!DOCTYPE ") }),
        ("an encoding name that is not registered", { $0.replacing("encoding=\"UTF(--)?8\"", "encoding=\"UTF-8\"") }),
        // One cause: a name without its colon would leave a tag with the same attribute twice.
        ("a namespace fault", { $0.withoutNamespaces() }),
        (
            "the end of a CDATA section in text",
            { $0.replacing("<!\\[CDATA\\[(?s:.)*?\\]\\]>", "").replacing("\\]\\]>+", "]]") }
        ),
    ]

    private func withoutNamespaces() -> Document {
        let value = "\"[^\"<]*\""
        let twice = "(\\s(xmlns(?::[^=\\s<>\"]*)?)=\(value)(?:[^<>\"]|\(value))*?)\\s\\2=\(value)"
        var document = self
        while true {
            let next = document.replacing(twice, "$1")
            if next.text == document.text { break }
            document = next
        }
        return document.replacing("(?<=\\s)xmlns(?=[\\s:=])", "ns").replacing("(?<!encoding=\"[^\"<>]{0,20}):", "_")
    }

    private func changed(to text: String) -> Document {
        var document = self
        document.text = text
        document.bytes = Array(text.utf8)
        return document
    }

    private func replacing(_ pattern: String, _ other: String) -> Document {
        changed(to: text.replacingOccurrences(of: pattern, with: other, options: .regularExpression))
    }
}
