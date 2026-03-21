//
//  VideoDetailView.swift
//  TellyPartyAssignment
//

import SwiftUI

struct VideoDetailView: View {
    let videoId: String

    @State private var content: VideoDisplayContent?
    @State private var loadError: String?
    @State private var isLoading = true

    var body: some View {
        Group {
            if let loadError, content == nil {
                ContentUnavailableView {
                    Label("Couldn’t load video", systemImage: "exclamationmark.triangle")
                } description: {
                    Text(loadError)
                        .font(.footnote)
                        .multilineTextAlignment(.center)
                }
                .padding()
            } else if let content {
                ScrollView {
                    VStack(alignment: .leading, spacing: 24) {
                        heroImage(url: content.thumbnailURL)

                        VStack(alignment: .leading, spacing: 10) {
                            Text(content.title)
                                .font(.title2.weight(.semibold))
                                .foregroundStyle(.primary)
                                .fixedSize(horizontal: false, vertical: true)

                            Text("ID \(content.videoId)")
                                .font(.caption.monospaced())
                                .foregroundStyle(.tertiary)
                        }

                        VStack(spacing: 0) {
                            if let author = content.author, !author.isEmpty {
                                metadataRow(icon: "person.fill", title: "Channel", value: author)
                                Divider().padding(.leading, 40)
                            }
                            if let views = content.formattedViews {
                                metadataRow(icon: "eye.fill", title: "Views", value: views)
                                Divider().padding(.leading, 40)
                            }
                            if let published = content.publishDate, !published.isEmpty {
                                metadataRow(icon: "calendar", title: "Published", value: published)
                            }
                        }
                        .padding(16)
                        .background(
                            RoundedRectangle(cornerRadius: 16, style: .continuous)
                                .fill(Color(.secondarySystemGroupedBackground))
                        )

                        if !content.descriptionText.isEmpty {
                            VStack(alignment: .leading, spacing: 10) {
                                Text("About")
                                    .font(.subheadline.weight(.semibold))
                                    .foregroundStyle(.secondary)
                                Text(content.descriptionText)
                                    .font(.body)
                                    .foregroundStyle(.primary)
                                    .lineSpacing(4)
                                    .textSelection(.enabled)
                                    .fixedSize(horizontal: false, vertical: true)
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(18)
                            .background(
                                RoundedRectangle(cornerRadius: 16, style: .continuous)
                                    .fill(Color(.secondarySystemGroupedBackground))
                            )
                        }
                    }
                    .padding(.horizontal, 20)
                    .padding(.vertical, 16)
                    .padding(.bottom, 24)
                }
                .scrollIndicators(.hidden)
            } else if isLoading {
                ProgressView()
                    .scaleEffect(1.15)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .background(Color(.systemGroupedBackground))
        .navigationTitle(content?.title ?? "Video")
        .navigationBarTitleDisplayMode(.inline)
        .task(id: videoId) { await load() }
    }

    @ViewBuilder
    private func heroImage(url: URL?) -> some View {
        Group {
            if let url {
                AsyncImage(url: url) { phase in
                    switch phase {
                    case .empty:
                        ZStack {
                            RoundedRectangle(cornerRadius: 20, style: .continuous)
                                .fill(Color(.secondarySystemFill))
                            ProgressView()
                        }
                    case let .success(image):
                        image
                            .resizable()
                            .scaledToFill()
                    case .failure:
                        heroPlaceholder
                    @unknown default:
                        heroPlaceholder
                    }
                }
            } else {
                heroPlaceholder
            }
        }
        .frame(maxWidth: .infinity)
        .frame(height: 200)
        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .strokeBorder(Color.primary.opacity(0.06), lineWidth: 1)
        )
        .shadow(color: .black.opacity(0.12), radius: 16, x: 0, y: 8)
    }

    private var heroPlaceholder: some View {
        ZStack {
            LinearGradient(
                colors: [
                    Color(.secondarySystemFill),
                    Color(.tertiarySystemFill)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            Image(systemName: "play.rectangle.fill")
                .font(.system(size: 48, weight: .light))
                .symbolRenderingMode(.hierarchical)
                .foregroundStyle(.secondary)
        }
    }

    private func metadataRow(icon: String, title: String, value: String) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: icon)
                .font(.body.weight(.medium))
                .foregroundStyle(.secondary)
                .frame(width: 28, alignment: .center)
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.caption.weight(.medium))
                    .foregroundStyle(.tertiary)
                Text(value)
                    .font(.body)
                    .foregroundStyle(.primary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
        }
        .padding(.vertical, 10)
    }

    @MainActor
    private func load() async {
        loadError = nil
        isLoading = true
        defer { isLoading = false }

        do {
            let player = try await YouTubeDemoSession.service.fetchPlayer(
                videoId: videoId,
                cookies: ""
            )
            let details = player.videoDetails
            let published = player.microformat?.playerMicroformatRenderer?.publishDate

            content = VideoDisplayContent(
                videoId: videoId,
                title: (details?.title).flatMap { $0.isEmpty ? nil : $0 } ?? "Untitled",
                author: details?.author,
                viewCountRaw: details?.viewCount,
                publishDate: published,
                descriptionText: details?.shortDescription ?? "",
                thumbnailURL: details?.bestThumbnailURL
            )
        } catch {
            content = nil
            loadError = error.localizedDescription
        }
    }
}

// MARK: - Display model

private struct VideoDisplayContent {
    let videoId: String
    let title: String
    let author: String?
    let viewCountRaw: String?
    let publishDate: String?
    let descriptionText: String
    let thumbnailURL: URL?

    var formattedViews: String? {
        guard let raw = viewCountRaw, !raw.isEmpty else { return nil }
        if let n = Int64(raw) {
            return NumberFormatter.localizedString(from: NSNumber(value: n), number: .decimal)
        }
        return raw
    }
}

#Preview {
    NavigationStack {
        VideoDetailView(videoId: "dQw4w9WgXcQ")
    }
}
