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

struct ReleaseVersion: Comparable, CustomStringConvertible {

    // MARK: - Properties

    let description: String

    private let components: [Int]

    // MARK: - Lifecycle

    init?(
        _ string: String
    ) {
        let numbers = string.hasPrefix("v") ? String(string.dropFirst()) : string
        let components = numbers
            .split(separator: ".", omittingEmptySubsequences: false)
            .map { component -> Int? in
                guard
                    !component.isEmpty,
                    component.allSatisfy({ $0.isASCII && $0.isNumber })
                else {
                    return nil
                }

                return Int(component)
            }

        guard !components.contains(nil) else {
            return nil
        }

        description = numbers
        self.components = components.compactMap(\.self)
    }

    // MARK: - Public

    static func < (
        lhs: ReleaseVersion,
        rhs: ReleaseVersion
    ) -> Bool {
        let count = max(lhs.components.count, rhs.components.count)

        return lhs.padded(to: count).lexicographicallyPrecedes(rhs.padded(to: count))
    }

    static func == (
        lhs: ReleaseVersion,
        rhs: ReleaseVersion
    ) -> Bool {
        let count = max(lhs.components.count, rhs.components.count)

        return lhs.padded(to: count) == rhs.padded(to: count)
    }

    // MARK: - Private

    private func padded(
        to count: Int
    ) -> [Int] {
        components + Array(repeating: 0, count: count - components.count)
    }
}
