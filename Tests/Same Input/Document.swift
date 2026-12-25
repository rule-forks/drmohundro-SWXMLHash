import Foundation

struct Document {
    var bytes: [UInt8] = []
    var text: String = ""

    init(_ random: inout Random) {
        var xml = ""
        if random.chance(30) { xml += random.pick(Self.declarations) }
        if random.chance(8) { xml += random.pick(Self.doctypes) }
        if random.chance(10) { xml += random.pick(Self.misc) }
        xml += Self.element(&random, depth: 0)
        if random.chance(10) { xml += random.pick(Self.misc) }
        // Rare: the original ends its process on a processing instruction without data.
        if random.chance(1) { xml += "<?pi?>" }
        if random.chance(25) { xml = Self.broken(xml, &random) }
        text = xml
        switch random.number(1...20) {
        case 1: bytes = [0xEF, 0xBB, 0xBF] + Array(xml.utf8)
        case 2: bytes = Array(xml.data(using: .utf16) ?? Data())
        case 3 where !xml.hasPrefix("<?xml "):
            let declared = "<?xml version=\"1.0\" encoding=\"ISO-8859-1\"?>" + xml
            bytes = Array(declared.data(using: .isoLatin1) ?? Data(declared.utf8))
        default: bytes = Array(xml.utf8)
        }
        if random.chance(2) { bytes = Array(bytes.prefix(random.number(0...max(bytes.count, 1)))) }
    }

    static let declarations = [
        "<?xml version=\"1.0\"?>\n", "<?xml version=\"1.0\" encoding=\"UTF-8\"?>", "<?xml version=\"1.0\" standalone=\"yes\"?>\n",
        "<?xml version=\"1.1\"?>", " <?xml version=\"1.0\"?>", "<?xml version=\"1.0\" encoding=\"UTF8\"?>",
    ]
    static let doctypes = [
        "<!DOCTYPE a>", "<!DOCTYPEa>", "<!DOCTYPE a SYSTEM \"a.dtd\">\n", "<!DOCTYPE a [<!ENTITY e \"text\">]>",
        "<!DOCTYPE a [<!ENTITY e \"<b>x</b>\">]>", "<!DOCTYPE a [<!ATTLIST a d CDATA \"def\">]>",
        "<!DOCTYPE a [<!ELEMENT a (b*)><!ELEMENT b (#PCDATA)>]>",
    ]
    static let misc = ["<!-- c -->", "<?pi data?>", "\n", "  "]
    static let names = ["a", "b", "item", "Item", "p:q", "é", "x.y-z", "_n", "SWXMLHash_Root_Element"]
    static let words = [
        "x", "text", " ", "\n", "\r\n", "\t", "é", "€", "𝄞", "&amp;", "&lt;", "&gt;", "&apos;", "&quot;", "&#65;",
        "&#x20AC;", "&#10;", "]]", ">", "'", "\"", "&e;", "&nbsp;", "  two  ",
    ]

    static func element(_ random: inout Random, depth: Int) -> String {
        let name = random.pick(names)
        var tag = "<" + name
        for _ in 0..<random.number(0...3) where random.chance(60) {
            let key = random.pick(["id", "name", "ID", "xml:lang", "p:k", "d", "xmlns", "xmlns:p"])
            var value = key.hasPrefix("xmlns") ? random.pick(["urn:a", "urn:b", "http://example.com/n", ""]) : ""
            if !key.hasPrefix("xmlns") {
                for _ in 0..<random.number(0...3) { value += random.pick(words) }
                value = value.replacingOccurrences(of: "\"", with: "'")
            }
            tag += " " + key + "=\"" + value + "\""
        }
        if name.hasPrefix("p:") || tag.contains(" p:k=") {
            if !tag.contains("xmlns:p=") && random.chance(85) { tag += " xmlns:p=\"urn:p\"" }
        }
        if random.chance(15) { return tag + (random.chance(50) ? "/>" : " />") }
        var content = ""
        for _ in 0..<random.number(0...4) {
            switch random.number(1...10) {
            case 1, 2, 3: if depth < 4 { content += element(&random, depth: depth + 1) }
            case 4: content += "<![CDATA[" + random.pick(["", "x", "<a>&amp;</a>", "]] >", "é\r\n"]) + "]]>"
            case 5: content += random.pick(misc)
            default: for _ in 0..<random.number(1...4) { content += random.pick(words) }
            }
        }
        return tag + ">" + content + "</" + name + ">"
    }

    static func broken(_ xml: String, _ random: inout Random) -> String {
        var scalars = Array(xml.unicodeScalars)
        for _ in 0..<random.number(1...2) where !scalars.isEmpty {
            let at = random.number(0...(scalars.count - 1))
            switch random.number(1...4) {
            case 1: scalars.remove(at: at)
            case 2: scalars.insert(random.pick(["<", ">", "&", "\"", "/", "=", " ", "\u{1}", ";", ":", "!"]), at: at)
            case 3: scalars = Array(scalars.prefix(at))
            default: scalars.insert(scalars[at], at: at)
            }
        }
        var view = String.UnicodeScalarView()
        view.append(contentsOf: scalars)
        return String(view)
    }
}
