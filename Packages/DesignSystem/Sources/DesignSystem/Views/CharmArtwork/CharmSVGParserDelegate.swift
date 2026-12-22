// MIT License
//
// Copyright (c) 2026 Otávio Cordeiro
//
// Permission is hereby granted, free of charge, to any person obtaining a copy
// of this software and associated documentation files (the "Software"), to deal
// in the Software without restriction, including without limitation the rights
// to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
// copies of the Software, and to permit persons to whom the Software is
// furnished to do so, subject to the following conditions:
//
// The above copyright notice and this permission notice shall be included in all
// copies or substantial portions of the Software.
//
// THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
// IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
// FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
// AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
// LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
// OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
// SOFTWARE.

import SwiftUI

final class CharmSVGParserDelegate: NSObject, XMLParserDelegate {

    // MARK: - Properties

    private(set) var size: CGSize?
    private(set) var layers: [CharmArtwork.Layer] = []

    private var transforms: [CGAffineTransform] = []

    // MARK: - Internal

    func parser(
        _ parser: XMLParser,
        didStartElement elementName: String,
        namespaceURI: String?,
        qualifiedName: String?,
        attributes: [String: String]
    ) {
        let isSupported = switch elementName {
        case "svg": openViewport(attributes)
        case "path": appendLayer(attributes)
        default: false
        }

        if !isSupported {
            parser.abortParsing()
        }
    }

    func parser(
        _ parser: XMLParser,
        didEndElement elementName: String,
        namespaceURI: String?,
        qualifiedName: String?
    ) {
        if elementName == "svg" {
            transforms.removeLast()
        }
    }

    // MARK: - Private

    private func openViewport(
        _ attributes: [String: String]
    ) -> Bool {
        guard let viewBox = attributes["viewBox"].flatMap(CGRect.init(viewBox:)) else {
            return false
        }

        guard let parent = transforms.last else {
            size = viewBox.size
            transforms.append(CGAffineTransform(translationX: -viewBox.minX, y: -viewBox.minY))
            return true
        }

        guard
            let originX = coordinate(attributes["x"] ?? "0"),
            let originY = coordinate(attributes["y"] ?? "0"),
            let width = attributes["width"].flatMap(coordinate),
            let height = attributes["height"].flatMap(coordinate),
            width > 0,
            height > 0
        else {
            return false
        }

        let scale = min(width / viewBox.width, height / viewBox.height)

        transforms.append(
            CGAffineTransform(translationX: -viewBox.midX, y: -viewBox.midY)
                .concatenating(CGAffineTransform(scaleX: scale, y: scale))
                .concatenating(CGAffineTransform(translationX: originX + width / 2, y: originY + height / 2))
                .concatenating(parent)
        )
        return true
    }

    private func appendLayer(
        _ attributes: [String: String]
    ) -> Bool {
        guard
            let transform = transforms.last,
            let path = attributes["d"].flatMap(path),
            let opacity = coordinate(attributes["opacity"] ?? "1"),
            let fill = attributes["fill"].flatMap({ Color(svgHex: $0, opacity: opacity) })
        else {
            return false
        }

        layers.append(
            CharmArtwork.Layer(path: path.applying(transform), fill: fill)
        )
        return true
    }

    private func path(
        _ data: String
    ) -> Path? {
        var parser = SVGPathParser(data)

        return parser.parse()
    }

    private func coordinate(
        _ value: String
    ) -> CGFloat? {
        var scanner = SVGScanner(value)

        guard let number = scanner.scanNumber(), scanner.isAtEnd else {
            return nil
        }

        return number
    }
}

// MARK: - Private

private extension CGRect {

    init?(
        viewBox: String
    ) {
        var scanner = SVGScanner(viewBox)

        guard
            let originX = scanner.scanNumber(),
            let originY = scanner.scanNumber(),
            let width = scanner.scanNumber(),
            let height = scanner.scanNumber(),
            scanner.isAtEnd,
            width > 0,
            height > 0
        else {
            return nil
        }

        self.init(x: originX, y: originY, width: width, height: height)
    }
}

private extension Color {

    init?(
        svgHex: String,
        opacity: Double
    ) {
        let digits = svgHex.dropFirst()

        guard
            svgHex.hasPrefix("#"),
            digits.count == 6,
            digits.allSatisfy(\.isHexDigit),
            let value = UInt32(digits, radix: 16)
        else {
            return nil
        }

        self.init(
            .sRGB,
            red: Double(value >> 16 & 0xFF) / 255,
            green: Double(value >> 8 & 0xFF) / 255,
            blue: Double(value & 0xFF) / 255,
            opacity: min(max(opacity, 0), 1)
        )
    }
}
