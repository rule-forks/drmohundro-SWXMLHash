import Foundation

extension Document {
    static let causes: [(name: String, without: (Document) -> Document)] = [
        ("text given in pieces", { $0.replacing("&(amp|lt|gt|apos|quot|#x?[0-9A-F]+);|[^\\x00-\\x7F]", "q") }),
        ("an entity that is not declared", { $0.replacing("&(e|nbsp);", "") }),
        ("a carriage return", { $0.replacing("\r", "") }),
        ("version 1.1", { $0.replacing("version=\"1\\.1\"", "version=\"1.0\"") }),
        ("fewer than four bytes", { $0.bytes.count < 4 ? $0.changed(to: "<a/>") : $0 }),
        ("a namespace name that is no URI", { $0.replacing("(xmlns[^=]*=\")[^\"<>]+\"", "$1urn:a\"") }),
        ("a broken element declaration", { $0.replacing("<!ELEMENT[^>]*>", "") }),
        ("a target that begins with xm", { $0.replacing("<\\?xm(?!l[\\s?])[^\\s?<>]*", "<?pi") }),
        ("a processing instruction without data", { $0.replacing("<\\?([^\\s?<>]+)\\?>", "<?$1 d?>") }),
        ("no space after DOCTYPE", { $0.replacing("<!DOCTYPE(?=\\S)", "<!DOCTYPE ") }),
        ("an encoding name that is not registered", { $0.replacing("encoding=\"UTF(--)?8\"", "encoding=\"UTF-8\"") }),
        (
            "the end of a CDATA section in text",
            { $0.replacing("<!\\[CDATA\\[(?s:.)*?\\]\\]>", "").replacing("\\]\\]>+", "]]") }
        ),
    ]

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
