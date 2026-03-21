//
//  YouTubeDemoSession.swift
//  YouTubeSearchClient-iOS
//

import Foundation

/// Shared InnerTube session values.
enum YouTubeDemoSession {
    static let clientVersion = "2.20240301.00.00"

    static var service: YouTubeInnerTubeService {
        YouTubeInnerTubeService(
            configuration: YouTubeInnerTubeConfiguration(clientVersion: clientVersion)
        )
    }
}
