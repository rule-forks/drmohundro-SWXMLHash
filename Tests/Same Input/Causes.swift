import Foundation

extension Document {
    static let causes: [(name: String, without: (Document) -> Document)] = [
        ("text given in pieces", { $0.replacing("&(amp|lt|gt|apos|quot|#x?[0-9A-F]+);|[^\\x00-\\x7F]", "q") }),
        ("an entity that is not declared", { $0.replacing("&(e|nbsp);", "") }),
        ("a carriage return", { $0.replacing("\r", "") }),
        ("version 1.1", { $0.replacing("version=\"1\\.1\"", "version=\"1.0\"") }),
        ("another version number", { $0.replacing("version=\"1\\.(?![01]\")[0-9]+\"", "version=\"1.0\"") }),
        ("a version without digits after the point", { $0.replacing("version=\"1\\.\"", "version=\"1.0\"") }),
        ("fewer than four bytes", { min($0.bytes.count, $0.text.utf8.count) < 4 ? $0.changed(to: "<a/>") : $0 }),
        ("a relative namespace name", { $0.replacing("(xmlns[^=]*=\")(?![A-Za-z][A-Za-z0-9+.-]*:)[^\"<>]+\"", "$1urn:a\"") }),
        ("a target that begins with xm", { $0.replacing("<\\?xm(?!l[\\s?])[^\\s?<>]*", "<?pi") }),
        ("a processing instruction without data", { $0.replacing("<\\?([^\\s?<>]+)\\?>", "<?$1 d?>") }),
        ("no space after DOCTYPE", { $0.replacing("<!DOCTYPE(?=\\S)", "<!DOCTYPE ") }),
        ("an encoding that the bytes are not in", { $0.withoutByteOrderMarkOfUTF16() }),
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

    // UTF-16 with its byte order mark under a declaration that names UTF-8.
    private func withoutByteOrderMarkOfUTF16() -> Document {
        let marked = bytes.starts(with: [0xFF, 0xFE]) || bytes.starts(with: [0xFE, 0xFF])
        let declared = text.range(of: "^<\\?xml [^>]*encoding=\"UTF-8\"", options: .regularExpression) != nil
        return marked && declared ? changed(to: text) : self
    }

    private func changed(to text: String) -> Document {
        var document = self
        document.text = text
        document.bytes = Array(text.utf8)
        return document
    }

    private func replacing(_ pattern: String, _ other: String) -> Document {
        let next = text.replacingOccurrences(of: pattern, with: other, options: .regularExpression)
        // `changed` writes the bytes anew as UTF-8. A cause that finds nothing keeps them, so it gets no credit for that.
        return next == text ? self : changed(to: next)
    }
}
