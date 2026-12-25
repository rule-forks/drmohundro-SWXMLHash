//
//  FullXMLParser.swift
//  SWXMLHash
//
//  Copyright (c) 2014 David Mohundro
//
//  Permission is hereby granted, free of charge, to any person obtaining a copy
//  of this software and associated documentation files (the "Software"), to deal
//  in the Software without restriction, including without limitation the rights
//  to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
//  copies of the Software, and to permit persons to whom the Software is
//  furnished to do so, subject to the following conditions:
//
//  The above copyright notice and this permission notice shall be included in
//  all copies or substantial portions of the Software.
//
//  THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
//  IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
//  FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
//  AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
//  LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
//  OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN
//  THE SOFTWARE.
//

import Foundation

/// Builds the whole tree from the document's events.
class FullXMLParser: SimpleXmlParser {
    required init(_ options: XMLHashOptions) {
        root = XMLElement(name: rootElementName, options: options)
        self.options = options
    }

    let root: XMLElement
    var parentStack = Stack<XMLElement>()
    let options: XMLHashOptions
}

extension FullXMLParser {

    func parse(_ data: Data) -> XMLIndexer {
        parentStack.removeAll()
        parentStack.push(root)

        let parsingError = Reading.read(data, processingNamespaces: options.shouldProcessNamespaces) { item in
            switch item {
            case .start(let name, let attributes):
                let currentNode =
                    parentStack
                    .top()
                    .addElement(name, withAttributes: attributes, caseInsensitive: options.caseInsensitive)
                parentStack.push(currentNode)

            case .text(let string):
                parentStack.top().addText(string)

            case .end:
                parentStack.drop()
            }
        }

        if options.detectParsingErrors, let parsingError {
            return XMLIndexer.parsingError(parsingError)
        }
        return XMLIndexer(root)
    }
}
