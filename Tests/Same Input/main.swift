import Foundation
import SWXMLHash

Same(
    make: Document.init,
    show: { $0.text.debugDescription + " (\($0.bytes.count) bytes)" },
    causes: Document.causes,
    operations: [
        ("read a text", { try Reading.read($0.text.data(using: .utf8) ?? Data()) }),
        ("read bytes", { try Reading.read(Data($0.bytes)) }),
        ("read with namespaces", { try Reading.read(Data($0.bytes)) { $0.shouldProcessNamespaces = true } }),
        ("read lazily", { try Reading.lazily(Data($0.bytes)) }),
    ]
).run()
