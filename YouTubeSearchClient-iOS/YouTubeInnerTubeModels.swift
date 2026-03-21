//
//  YouTubeInnerTubeModels.swift
//  YouTubeSearchClient-iOS
//

import Foundation

// MARK: - Shared request context

struct InnerTubeClientContext: Encodable {
    var client: InnerTubeClient

    struct InnerTubeClient: Encodable {
        let clientName: String
        let clientVersion: String
        let hl: String
        let gl: String
    }
}

// MARK: - Player

struct PlayerPlaybackContext: Encodable {
    let contentPlaybackContext: PlayerContentPlaybackContext
}

struct PlayerContentPlaybackContext: Encodable {
    let html5Preference: String
}

struct PlayerRequestBody: Encodable {
    let videoId: String
    let context: InnerTubeClientContext
    let playbackContext: PlayerPlaybackContext
    let contentCheckOk: Bool
    let racyCheckOk: Bool
}

/// Subset of the `/youtubei/v1/player` JSON used by the app.
struct PlayerAPIResponse: Decodable {
    let videoDetails: VideoDetails?
    let microformat: PlayerMicroformatWrapper?
}

struct VideoThumbnailResource: Decodable {
    let thumbnails: [VideoThumbnail]?
}

struct VideoThumbnail: Decodable {
    let url: String
    let width: Int?
    let height: Int?
}

struct VideoDetails: Decodable {
    let title: String?
    let shortDescription: String?
    /// YouTube may return a JSON string or number.
    let viewCount: String?
    let author: String?
    let thumbnail: VideoThumbnailResource?

    enum CodingKeys: String, CodingKey {
        case title
        case shortDescription
        case viewCount
        case author
        case thumbnail
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        title = try container.decodeIfPresent(String.self, forKey: .title)
        shortDescription = try container.decodeIfPresent(String.self, forKey: .shortDescription)
        author = try container.decodeIfPresent(String.self, forKey: .author)
        thumbnail = try container.decodeIfPresent(VideoThumbnailResource.self, forKey: .thumbnail)

        if let string = try? container.decodeIfPresent(String.self, forKey: .viewCount) {
            viewCount = string
        } else if let int = try? container.decodeIfPresent(Int.self, forKey: .viewCount) {
            viewCount = String(int)
        } else if let int64 = try? container.decodeIfPresent(Int64.self, forKey: .viewCount) {
            viewCount = String(int64)
        } else {
            viewCount = nil
        }
    }

    /// Prefers the largest thumbnail entry from the player payload.
    var bestThumbnailURL: URL? {
        guard let thumbs = thumbnail?.thumbnails, !thumbs.isEmpty else { return nil }
        let best = thumbs.max(by: { ($0.width ?? 0) < ($1.width ?? 0) })
        guard var s = best?.url, !s.isEmpty else { return nil }
        if s.hasPrefix("//") {
            s = "https:\(s)"
        }
        return URL(string: s)
    }
}

struct PlayerMicroformatWrapper: Decodable {
    let playerMicroformatRenderer: PlayerMicroformatRenderer?
}

struct PlayerMicroformatRenderer: Decodable {
    let publishDate: String?
}

// MARK: - Search

// MARK: - Minimal search body (matches youtube.com / Postman `query` + `context.client`)

struct MinimalSearchRequestBody: Encodable {
    let query: String
    let context: MinimalSearchContext

    struct MinimalSearchContext: Encodable {
        let client: MinimalSearchClient
    }

    struct MinimalSearchClient: Encodable {
        let clientName: String
        let clientVersion: String
    }
}

struct SearchAPIResponse: Decodable {
    let contents: SearchContentsRoot?
}

struct SearchContentsRoot: Decodable {
    let twoColumnSearchResultsRenderer: TwoColumnSearchResultsRenderer?
    let sectionListRenderer: SectionListRenderer?
}

struct TwoColumnSearchResultsRenderer: Decodable {
    let primaryContents: SearchPrimaryContents?
}

struct SearchPrimaryContents: Decodable {
    let sectionListRenderer: SectionListRenderer?
}

struct SectionListRenderer: Decodable {
    let contents: [SectionListContent]?
}

struct SectionListContent: Decodable {
    let itemSectionRenderer: ItemSectionRenderer?
}

struct ItemSectionRenderer: Decodable {
    let contents: [SearchResultItem]?
}

struct SearchResultItem: Decodable {
    let compactVideoRenderer: SearchVideoRenderer?
    let videoRenderer: SearchVideoRenderer?
}

/// `compactVideoRenderer` / `videoRenderer` payload with optional title runs.
struct SearchVideoRenderer: Decodable {
    let videoId: String
    let title: SearchTitleText?

    struct SearchTitleText: Decodable {
        let simpleText: String?
        let runs: [SearchTitleRun]?

        struct SearchTitleRun: Decodable {
            let text: String?
        }

        var plainText: String? {
            if let simpleText, !simpleText.isEmpty { return simpleText }
            let joined = runs?.compactMap(\.text).joined() ?? ""
            return joined.isEmpty ? nil : joined
        }
    }

    var displayTitle: String {
        if let t = title?.plainText, !t.isEmpty { return t }
        return videoId
    }
}

struct SearchVideoListItem: Identifiable, Hashable {
    var id: String { videoId }
    let videoId: String
    let title: String
}

extension SearchAPIResponse {
    /// First `videoId` found in common search result layouts.
    func firstVideoId() -> String? {
        videoResults().first?.videoId
    }

    /// All unique video rows from the first page of search results (order preserved).
    func videoResults() -> [SearchVideoListItem] {
        guard let root = contents else { return [] }
        var items: [SearchVideoListItem] = []
        var seen = Set<String>()

        func append(_ renderer: SearchVideoRenderer?) {
            guard let r = renderer else { return }
            guard seen.insert(r.videoId).inserted else { return }
            items.append(SearchVideoListItem(videoId: r.videoId, title: r.displayTitle))
        }

        if let primary = root.twoColumnSearchResultsRenderer?.primaryContents?.sectionListRenderer {
            collect(from: primary, append: append)
        }
        if let list = root.sectionListRenderer {
            collect(from: list, append: append)
        }
        return items
    }

    private func collect(from sectionList: SectionListRenderer, append: (SearchVideoRenderer?) -> Void) {
        for section in sectionList.contents ?? [] {
            guard let rowItems = section.itemSectionRenderer?.contents else { continue }
            for item in rowItems {
                append(item.compactVideoRenderer)
                append(item.videoRenderer)
            }
        }
    }
}
