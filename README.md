# drmohundro-SWXMLHash

A fork of [drmohundro/SWXMLHash](https://github.com/drmohundro/SWXMLHash) 8.1.1: its API over rule.codes' packages. Not affiliated with drmohundro.

The original is the work of drmohundro, under the MIT licence, and is available at the link above. Its code in this fork keeps that licence and its notice (`LICENSE-MIT`). rule.codes' own code is under the AGPL 3.0 only, so the package as a whole is under the AGPL 3.0 (`LICENSE`), or under the [commercial licence](https://rule.codes/licence), which is not on sale yet.

The API of [SWXMLHash](https://github.com/drmohundro/SWXMLHash) 8.1.1, over rule.codes' reader of XML.

Code that is written against SWXMLHash builds against this package when its manifest changes the lines below. The module is still `SWXMLHash`, and SWXMLHash's own tests pass against it.

| SWXMLHash's name | What gives it here |
|---|---|
| Reading a document, whole or lazily | [w3c-xml](https://github.com/rule-codes/w3c-xml), rule.codes' reader of XML 1.0 and its namespaces, in place of Foundation's `XMLParser` |
| `XMLIndexer`, `XMLElement`, `XMLHashOptions` and the deserialization protocols | SWXMLHash's code |

```swift
// SWXMLHash's package
.package(url: "https://github.com/drmohundro/SWXMLHash.git", from: "8.1.1")
.product(name: "SWXMLHash", package: "SWXMLHash")

// This fork
.package(url: "https://github.com/rule-forks/drmohundro-SWXMLHash", branch: "main")
.product(name: "SWXMLHash", package: "drmohundro-SWXMLHash")
```

On Apple platforms the manifest also declares at least version 27 for each platform it builds for, because this package does:

```swift
platforms: [.macOS("27.0"), .iOS("27.0")]
```

SwiftPM names a package by the last part of its URL, so the `package:` name changes in every product the manifest takes from it. A target that takes SWXMLHash by the name `"SWXMLHash"` alone also changes to `.product(…)` as above.

Where another dependency still takes the original, the root package also sets a mirror, with the original's URL exactly as that dependency writes it, `.git` included:

```sh
swift package config set-mirror --original https://github.com/drmohundro/SWXMLHash.git --mirror https://github.com/rule-forks/drmohundro-SWXMLHash
```

On Apple platforms a mirror helps only where the package that takes the original declares version 27 too: SwiftPM refuses a package that depends on one with a higher minimum version than its own. Most libraries declare a lower one, and such a library needs a fork of its own before it can stand beside this one there. Linux has no such limit.

Name the branch `main`: there are no version tags until rule.codes' packages have theirs. It builds with Swift 6.4 for Linux and for macOS, iOS, tvOS, watchOS and visionOS 27. No rule.codes package depends on this one.

## Reading a faulty document

A document that is not well-formed XML is read up to its first fault. The original often reads on past it, also where `detectParsingErrors` is false, its default: a text meant as HTML, with `&nbsp;` or a `<br>` that is never closed, gives less here.

The `line` and `column` of a `ParsingError` are those of rule.codes' reader. The original takes them from Foundation, which gives 0 and 0 on Linux.

## What differs from SWXMLHash 8.1.1

`rule codes fork input` gives both packages the same documents, made from a seed by `Tests/Same Input`, and finds these differences and no other:

- input `another result before a refusal`: a faulty document gives what was read before its first fault. The original often reads on. XML 1.0 lets a processor pass nothing more on in the normal way after a fatal error.
- input `an entity that is not declared`: a fault here. The original leaves the reference out and reads on. XML 1.0 asks for a declaration.
- input `the end of a CDATA section in text`: `]]>` in text is a fault here, as XML 1.0 says.
- input `no space after DOCTYPE`: a fault here, as XML 1.0 says. The original reads `<!DOCTYPEa>`.
- input `an encoding that the bytes are not in`: UTF-16 under a declaration that names UTF-8 is a fault here, as XML 1.0 says. The original reads the document.
- input `an encoding name that is not registered`: a name such as `UTF8` is refused here. The original reads the document.
- input `fewer than four bytes`: such a text is no document and is reported as a fault. The original reports none.
- input `a carriage return`: a line ends with one line feed, also inside a CDATA section, as XML 1.0 says. The original keeps the carriage return there.
- input `version 1.1` on Linux: read as XML 1.0 without a fault, as XML 1.0 says. The original reports a fault.
- input `another version number` on Linux: a version such as `1.00` is read as 1.0, as XML 1.0 says. The original reports a fault.
- input `a version without digits after the point`: `1.` is no version number, as XML 1.0 says, and is a fault here.
- input `a target that begins with xm` on Linux: a processing instruction such as `<?xmll ?>` is no fault here. The original reports one.
- input `a processing instruction without data` on Linux: such as `<?pi?>`, read here. The original ends the process.
- input `a namespace fault`: a prefix that is not declared, `xmlns:p=""`, a name with an empty part or two colons, a namespace declared twice on one element or a namespace name such as `>urn:a` is a fault here, as Namespaces in XML 1.0 says. The original on Apple platforms reports no fault; on Linux it reports one and reads on further.
- input `text given in pieces`: the text between two tags, comments or CDATA sections is one `TextElement`. The original also splits it at each reference and at some characters outside ASCII. `text` is the same; `children` holds fewer elements.
- input `a relative namespace name`: rule.codes' reader takes it; Namespaces in XML deprecates it and makes no fault of it. The original reports a fault.

## Notice

The names, tests and code of SWXMLHash are David Mohundro's and their contributors', under the MIT licence in `LICENSE-MIT`. Each file that comes from SWXMLHash keeps its notice.

## License

- rule.codes' own code: the AGPL 3.0 only (`LICENSE`), or the [commercial licence](https://rule.codes/licence), which is not on sale yet.
- The original's code: the MIT licence (`LICENSE-MIT`).
