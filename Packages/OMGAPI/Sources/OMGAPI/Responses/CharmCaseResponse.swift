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

public struct CharmCaseResponse: Decodable, Sendable {

    // MARK: - Properties

    public let request: RequestResponse
    public let response: Response
}

public extension CharmCaseResponse {

    // MARK: - Nested types

    struct Response: Decodable, Sendable {

        // MARK: - Nested types

        private enum CodingKeys: String, CodingKey {

            case isPublic = "public"
            case charms
        }

        // MARK: - Properties

        public let isPublic: Bool
        public let charms: [CharmResponse]
    }
}

public extension CharmCaseResponse.Response {

    // MARK: - Nested types

    struct CharmResponse: Decodable, Sendable {

        // MARK: - Nested types

        private enum CodingKeys: String, CodingKey {

            case id
            case charm
            case name
            case sender = "from"
            case recipient = "to"
            case fromFormerMember = "from_former_member"
            case toFormerMember = "to_former_member"
            case given
            case timestamp
            case note
            case notePrivate = "note_private"
            case noteHidden = "note_hidden"
        }

        // MARK: - Properties

        public let id: Int
        public let charm: String
        public let name: String
        public let sender: String?
        public let recipient: String?
        public let fromFormerMember: Bool
        public let toFormerMember: Bool
        public let given: String
        public let timestamp: Int
        public let note: String?
        public let notePrivate: Bool
        public let noteHidden: Bool

        // MARK: - Lifecycle

        public init(
            from decoder: Decoder
        ) throws {
            let container = try decoder.container(keyedBy: CodingKeys.self)

            id = try container.decode(
                Int.self,
                forKey: .id
            )

            charm = try container.decode(
                String.self,
                forKey: .charm
            )

            name = try container.decode(
                String.self,
                forKey: .name
            )

            sender = try container.decodeIfPresent(
                String.self,
                forKey: .sender
            )

            recipient = try container.decodeIfPresent(
                String.self,
                forKey: .recipient
            )

            fromFormerMember = try container.decodeIfPresent(
                Bool.self,
                forKey: .fromFormerMember
            ) ?? false

            toFormerMember = try container.decodeIfPresent(
                Bool.self,
                forKey: .toFormerMember
            ) ?? false

            given = try container.decode(
                String.self,
                forKey: .given
            )

            timestamp = try container.decode(
                Int.self,
                forKey: .timestamp
            )

            note = try container.decodeIfPresent(
                String.self,
                forKey: .note
            )

            notePrivate = try container.decodeIfPresent(
                Bool.self,
                forKey: .notePrivate
            ) ?? false

            noteHidden = try container.decodeIfPresent(
                Bool.self,
                forKey: .noteHidden
            ) ?? false
        }
    }
}
