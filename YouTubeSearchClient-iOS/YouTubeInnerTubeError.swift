//
//  YouTubeInnerTubeError.swift
//  YouTubeSearchClient-iOS
//

import Foundation

enum YouTubeInnerTubeError: Error {
    case invalidResponse
    case httpFailure(statusCode: Int, body: Data?)
    case decoding(underlying: Error)
    case noVideoInSearchResults
}

extension YouTubeInnerTubeError: LocalizedError {
    var errorDescription: String? {
        switch self {
        case .invalidResponse:
            return "The server response was not a valid HTTP URL response."
        case let .httpFailure(statusCode, _):
            return "Request failed with HTTP status \(statusCode)."
        case let .decoding(underlying):
            return "Failed to decode response: \(underlying.localizedDescription)"
        case .noVideoInSearchResults:
            return "No video results were found for that query."
        }
    }
}
