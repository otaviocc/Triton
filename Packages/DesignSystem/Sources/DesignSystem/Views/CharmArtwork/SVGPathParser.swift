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

struct SVGPathParser {

    // MARK: - Nested types

    private enum Command: Character {

        case move = "m"
        case line = "l"
        case horizontalLine = "h"
        case verticalLine = "v"
        case curve = "c"
        case smoothCurve = "s"
        case close = "z"
    }

    // MARK: - Properties

    private var scanner: SVGScanner
    private var path = Path()
    private var current = CGPoint.zero
    private var subpathStart = CGPoint.zero
    private var lastCurveControl: CGPoint?

    // MARK: - Lifecycle

    init(
        _ data: String
    ) {
        scanner = SVGScanner(data)
    }

    // MARK: - Internal

    mutating func parse() -> Path? {
        while !scanner.isAtEnd {
            guard
                let letter = scanner.scanLetter(),
                let command = Command(rawValue: Character(letter.lowercased())),
                command == .move || !path.isEmpty,
                append(command, isRelative: letter.isLowercase)
            else {
                return nil
            }
        }

        return path.isEmpty ? nil : path
    }

    // MARK: - Private

    private mutating func append(
        _ command: Command,
        isRelative: Bool
    ) -> Bool {
        if command == .close {
            path.closeSubpath()
            current = subpathStart
            lastCurveControl = nil
            return true
        }

        var segment = command

        repeat {
            guard appendSegment(segment, origin: isRelative ? current : .zero) else { return false }

            if segment == .move {
                segment = .line
            }
        } while scanner.isAtNumber

        return true
    }

    private mutating func appendSegment(
        _ command: Command,
        origin: CGPoint
    ) -> Bool {
        switch command {
        case .horizontalLine, .line, .move, .verticalLine:
            guard let point = scanEndPoint(of: command, from: origin) else { return false }

            if command == .move {
                path.move(to: point)
                subpathStart = point
            } else {
                path.addLine(to: point)
            }

            finishSegment(at: point)
            return true
        case .curve:
            guard let control = scanPoint(from: origin) else { return false }

            return appendCurve(control1: control, origin: origin)
        case .smoothCurve:
            return appendCurve(control1: reflectedControl, origin: origin)
        case .close:
            return false
        }
    }

    private var reflectedControl: CGPoint {
        guard let lastCurveControl else { return current }

        return CGPoint(
            x: 2 * current.x - lastCurveControl.x,
            y: 2 * current.y - lastCurveControl.y
        )
    }

    private mutating func appendCurve(
        control1: CGPoint,
        origin: CGPoint
    ) -> Bool {
        guard
            let control2 = scanPoint(from: origin),
            let point = scanPoint(from: origin)
        else {
            return false
        }

        path.addCurve(to: point, control1: control1, control2: control2)
        finishSegment(at: point, curveControl: control2)
        return true
    }

    private mutating func finishSegment(
        at point: CGPoint,
        curveControl: CGPoint? = nil
    ) {
        current = point
        lastCurveControl = curveControl
    }

    private mutating func scanEndPoint(
        of command: Command,
        from origin: CGPoint
    ) -> CGPoint? {
        switch command {
        case .horizontalLine:
            scanner.scanNumber().map { CGPoint(x: origin.x + $0, y: current.y) }
        case .verticalLine:
            scanner.scanNumber().map { CGPoint(x: current.x, y: origin.y + $0) }
        default:
            scanPoint(from: origin)
        }
    }

    private mutating func scanPoint(
        from origin: CGPoint
    ) -> CGPoint? {
        guard
            let offsetX = scanner.scanNumber(),
            let offsetY = scanner.scanNumber()
        else {
            return nil
        }

        return CGPoint(x: origin.x + offsetX, y: origin.y + offsetY)
    }
}
