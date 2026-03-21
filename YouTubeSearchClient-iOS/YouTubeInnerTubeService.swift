//
//  YouTubeInnerTubeService.swift
//  YouTubeSearchClient-iOS
//

import Foundation

struct YouTubeInnerTubeConfiguration: Sendable {
    /// Must match what YouTube expects for the WEB client (often synced with your cookie session).
    var clientVersion: String
    var hl: String
    var gl: String
    /// Optional; youtube.com often appends this as the `key` query item on `/youtubei/v1/*` calls.
    var innertubeApiKey: String?

    init(
        clientVersion: String,
        hl: String = "en",
        gl: String = "AE",
        innertubeApiKey: String? = nil
    ) {
        self.clientVersion = clientVersion
        self.hl = hl
        self.gl = gl
        self.innertubeApiKey = innertubeApiKey
    }
}

/// Thin `youtubei` client using `URLSession` (no third-party dependencies).
final class YouTubeInnerTubeService {
    private let session: URLSession
    private let configuration: YouTubeInnerTubeConfiguration
    private let encoder: JSONEncoder
    private let decoder: JSONDecoder

    init(
        session: URLSession = .shared,
        configuration: YouTubeInnerTubeConfiguration,
        encoder: JSONEncoder = JSONEncoder(),
        decoder: JSONDecoder = JSONDecoder()
    ) {
        self.session = session
        self.configuration = configuration
        self.encoder = encoder
        self.decoder = decoder
    }

    /// `POST /youtubei/v1/player` — `clientVersion` comes from ``YouTubeInnerTubeConfiguration``.
    func fetchPlayer(videoId: String, cookies: String) async throws -> PlayerAPIResponse {
        let url = innertubeURL(path: "/youtubei/v1/player")
        let body = PlayerRequestBody(
            videoId: videoId,
            context: clientContext(),
            playbackContext: PlayerPlaybackContext(
                contentPlaybackContext: PlayerContentPlaybackContext(html5Preference: "HTML5_PREF_WANTS")
            ),
            contentCheckOk: true,
            racyCheckOk: true
        )
        return try await post(url: url, body: body, cookies: cookies)
    }

    /// `POST /youtubei/v1/search` using a minimal body (`query` + `context.client` only), matching typical WEB / Postman calls.
    func searchVideos(query: String, cookies: String) async throws -> [SearchVideoListItem] {
        let url = innertubeURL(path: "/youtubei/v1/search")
        let body = MinimalSearchRequestBody(
            query: query,
            context: MinimalSearchRequestBody.MinimalSearchContext(
                client: MinimalSearchRequestBody.MinimalSearchClient(
                    clientName: "WEB",
                    clientVersion: configuration.clientVersion
                )
            )
        )
        let response: SearchAPIResponse = try await post(url: url, body: body, cookies: cookies)
        let items = response.videoResults()
        guard !items.isEmpty else {
            throw YouTubeInnerTubeError.noVideoInSearchResults
        }
        return items
    }

    /// First video id from ``searchVideos(query:cookies:)``.
    func searchFirstVideoId(query: String, cookies: String) async throws -> String {
        try await searchVideos(query: query, cookies: cookies)[0].videoId
    }

    // MARK: - Private

    private func clientContext() -> InnerTubeClientContext {
        InnerTubeClientContext(
            client: .init(
                clientName: "WEB",
                clientVersion: configuration.clientVersion,
                hl: configuration.hl,
                gl: configuration.gl,
            )
        )
    }

    private func innertubeURL(path: String) -> URL {
        var components = URLComponents()
        components.scheme = "https"
        components.host = "www.youtube.com"
        components.path = path
        var items: [URLQueryItem] = [URLQueryItem(name: "prettyPrint", value: "false")]
        if let key = configuration.innertubeApiKey?.trimmingCharacters(in: .whitespacesAndNewlines), !key.isEmpty {
            items.append(URLQueryItem(name: "key", value: key))
        }
        components.queryItems = items
        guard let url = components.url else {
            preconditionFailure("Invalid InnerTube URL components for path: \(path)")
        }
        return url
    }

    private func post<Response: Decodable, Body: Encodable>(
        url: URL,
        body: Body,
        cookies: String
    ) async throws -> Response {
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("1", forHTTPHeaderField: "x-youtube-client-name")
        request.setValue(configuration.clientVersion, forHTTPHeaderField: "x-youtube-client-version")
        request.setValue("https://www.youtube.com", forHTTPHeaderField: "Origin")
        request.setValue("https://www.youtube.com/", forHTTPHeaderField: "Referer")
        request.setValue(cookies, forHTTPHeaderField: "Cookie")
        request.httpBody = try encoder.encode(body)

        let data: Data
        let urlResponse: URLResponse
        do {
            (data, urlResponse) = try await session.data(for: request)
        } catch {
            throw error
        }

        guard let http = urlResponse as? HTTPURLResponse else {
            throw YouTubeInnerTubeError.invalidResponse
        }

        guard (200...299).contains(http.statusCode) else {
            throw YouTubeInnerTubeError.httpFailure(statusCode: http.statusCode, body: data)
        }

        do {
            return try decoder.decode(Response.self, from: data)
        } catch {
            throw YouTubeInnerTubeError.decoding(underlying: error)
        }
    }
}
