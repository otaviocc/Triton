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

import MicroClient

/// Creates requests for the omg.lol Charms endpoints.
public enum CharmsRequestFactory {

    /// Creates a request for the catalogue of every charm, without artwork.
    public static func makeCharmsRequest() -> NetworkRequest<VoidRequest, CharmsResponse> {
        .init(
            path: "/charms",
            method: .get
        )
    }

    /// Creates a request for a single catalogue charm, including its SVG artwork.
    public static func makeCharmRequest(
        charm: String
    ) -> NetworkRequest<VoidRequest, SingleCharmResponse> {
        .init(
            path: "/charms/\(charm)",
            method: .get
        )
    }

    /// Creates a request for the charms an address has received; unauthenticated requests return public data only.
    public static func makeReceivedCharmsRequest(
        address: String
    ) -> NetworkRequest<VoidRequest, CharmCaseResponse> {
        .init(
            path: "/address/\(address)/charms",
            method: .get
        )
    }

    /// Creates a request for the charms an address has given; unauthenticated requests return public data only.
    public static func makeSentCharmsRequest(
        address: String
    ) -> NetworkRequest<VoidRequest, CharmCaseResponse> {
        .init(
            path: "/address/\(address)/charms/sent",
            method: .get
        )
    }

    /// Creates a request to give a charm to another address, which also emails the recipient.
    ///
    /// - Parameters:
    ///   - address: The address giving the charm
    ///   - charm: The catalogue identifier of the charm
    ///   - recipient: The address receiving the charm
    ///   - note: The note sent with the charm, or `nil` to send none
    ///   - isNotePrivate: Whether the recipient is prevented from ever showing the note publicly
    public static func makeGiveCharmRequest(
        address: String,
        charm: String,
        recipient: String,
        note: String?,
        isNotePrivate: Bool
    ) -> NetworkRequest<GiveCharmRequest, CharmMessageResponse> {
        let payload = GiveCharmRequest(
            charm: charm,
            recipient: recipient,
            note: note,
            notePrivate: isNotePrivate
        )

        return .init(
            path: "/address/\(address)/charms",
            method: .post,
            body: payload
        )
    }

    /// Creates a request for the visibility settings of an address's Charm Case.
    public static func makeSettingsRequest(
        address: String
    ) -> NetworkRequest<VoidRequest, CharmSettingsResponse> {
        .init(
            path: "/address/\(address)/charms/settings",
            method: .get
        )
    }

    /// Creates a request to update the Charm Case settings, leaving each `nil` setting unchanged.
    public static func makeUpdateSettingsRequest(
        address: String,
        isPublic: Bool?,
        showsSent: Bool?
    ) -> NetworkRequest<UpdateCharmSettingsRequest, CharmSettingsResponse> {
        let payload = UpdateCharmSettingsRequest(
            isPublic: isPublic,
            showSent: showsSent
        )

        return .init(
            path: "/address/\(address)/charms/settings",
            method: .patch,
            body: payload
        )
    }

    /// Creates a request to hide or show a received note; showing a note its sender kept private fails with a 422.
    public static func makeUpdateNoteRequest(
        address: String,
        id: Int,
        isHidden: Bool
    ) -> NetworkRequest<UpdateCharmNoteRequest, CharmMessageResponse> {
        let payload = UpdateCharmNoteRequest(
            noteHidden: isHidden
        )

        return .init(
            path: "/address/\(address)/charms/\(id)",
            method: .patch,
            body: payload
        )
    }

    /// Creates a request to irreversibly delete the note of a received charm, keeping the charm.
    public static func makeDeleteNoteRequest(
        address: String,
        id: Int
    ) -> NetworkRequest<VoidRequest, CharmMessageResponse> {
        .init(
            path: "/address/\(address)/charms/\(id)/note",
            method: .delete
        )
    }
}
