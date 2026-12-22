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

import Foundation

struct SVGScanner {

    // MARK: - Properties

    private var remaining: Substring.UTF8View

    var isAtEnd: Bool {
        mutating get {
            skipSeparators()
            return remaining.isEmpty
        }
    }

    var isAtNumber: Bool {
        mutating get {
            skipSeparators()
            return remaining.first.map { !$0.isLetter } ?? false
        }
    }

    // MARK: - Lifecycle

    init(
        _ string: String
    ) {
        remaining = Substring(string).utf8
    }

    // MARK: - Internal

    mutating func scanLetter() -> Character? {
        skipSeparators()

        guard let byte = remaining.first, byte.isLetter else { return nil }

        remaining.removeFirst()
        return Character(UnicodeScalar(byte))
    }

    mutating func scanNumber() -> CGFloat? {
        skipSeparators()

        var end = remaining.startIndex
        skipSign(from: &end)
        skipDigits(from: &end)

        if end < remaining.endIndex, remaining[end] == UInt8(ascii: ".") {
            remaining.formIndex(after: &end)
            skipDigits(from: &end)
        }

        skipExponent(from: &end)

        guard
            let number = Double(Substring(remaining[..<end])),
            number.isFinite
        else {
            return nil
        }

        remaining = remaining[end...]
        return number
    }

    // MARK: - Private

    private mutating func skipSeparators() {
        remaining = remaining.drop(while: \.isSeparator)
    }

    private func skipSign(
        from index: inout Substring.UTF8View.Index
    ) {
        if index < remaining.endIndex, remaining[index].isSign {
            remaining.formIndex(after: &index)
        }
    }

    private func skipDigits(
        from index: inout Substring.UTF8View.Index
    ) {
        while index < remaining.endIndex, remaining[index].isDigit {
            remaining.formIndex(after: &index)
        }
    }

    private func skipExponent(
        from index: inout Substring.UTF8View.Index
    ) {
        guard index < remaining.endIndex, remaining[index] | 0x20 == UInt8(ascii: "e") else { return }

        var end = remaining.index(after: index)
        skipSign(from: &end)

        guard end < remaining.endIndex, remaining[end].isDigit else { return }

        skipDigits(from: &end)
        index = end
    }
}

// MARK: - Private

private extension UInt8 {

    var isSeparator: Bool {
        self == UInt8(ascii: ",") || self == UInt8(ascii: " ") || (0x09...0x0D).contains(self)
    }

    var isSign: Bool {
        self == UInt8(ascii: "-") || self == UInt8(ascii: "+")
    }

    var isDigit: Bool {
        (UInt8(ascii: "0")...UInt8(ascii: "9")).contains(self)
    }

    var isLetter: Bool {
        (UInt8(ascii: "a")...UInt8(ascii: "z")).contains(self | 0x20)
    }
}
