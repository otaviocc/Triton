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

public struct WordwrapEntriesResponse: Decodable, Sendable {

    // MARK: - Properties

    public let request: RequestResponse
    public let response: Response
}

public extension WordwrapEntriesResponse {

    // MARK: - Nested types

    struct Response: Decodable, Sendable {

        // MARK: - Properties

        public let message: String
        public let entries: [EntryResponse]
    }
}

public extension WordwrapEntriesResponse.Response {

    // MARK: - Nested types

    struct EntryResponse: Decodable, Sendable {

        // MARK: - Nested types

        private enum CodingKeys: String, CodingKey {

            case entry
            case url
            case published
            case created
            case updated
            case text
            case allowReplies = "allow_replies"
            case mastodon
        }

        // MARK: - Properties

        public let entry: String
        public let url: String
        public let published: Bool
        public let created: String
        public let updated: String
        public let text: String
        public let allowReplies: Bool
        public let mastodon: String?

        // MARK: - Lifecycle

        public init(
            from decoder: Decoder
        ) throws {
            let container = try decoder.container(
                keyedBy: CodingKeys.self
            )

            entry = try container.decode(
                String.self,
                forKey: .entry
            )

            text = try container.decode(
                String.self,
                forKey: .text
            )

            created = try container.decode(
                String.self,
                forKey: .created
            )

            let url = try? container.decode(
                String.self,
                forKey: .url
            )
            self.url = url ?? ""

            let published = try? container.decode(
                Bool.self,
                forKey: .published
            )
            self.published = published ?? false

            let updated = try? container.decode(
                String.self,
                forKey: .updated
            )
            self.updated = updated ?? created

            let allowReplies = try? container.decode(
                Bool.self,
                forKey: .allowReplies
            )
            self.allowReplies = allowReplies ?? false

            mastodon = try? container.decode(
                String.self,
                forKey: .mastodon
            )
        }
    }
}
