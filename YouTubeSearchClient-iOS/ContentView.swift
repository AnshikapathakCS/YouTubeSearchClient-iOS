//
//  ContentView.swift
//  TellyPartyAssignment
//
//  Created by Slim Shady on 21/03/2026.
//

import SwiftUI

struct ContentView: View {
    private static let debounceNanoseconds: UInt64 = 450_000_000 // 0.45s
    private static let defaultSearchQuery = "Tellypart"

    @State private var query = ContentView.defaultSearchQuery
    @State private var results: [SearchVideoListItem] = []
    @State private var isSearching = false
    @State private var errorMessage: String?
    /// Debounce work is **not** tied to view lifecycle (unlike `.task`), so popping back from detail does not re-fetch.
    @State private var debouncedSearchTask: Task<Void, Never>?
    /// `onAppear` can run again when popping from a pushed screen; only the first load should auto-search.
    @State private var didRunInitialSearch = false
    /// Avoids showing the empty state before the first search finishes.
    @State private var hasCompletedASearch = false

    var body: some View {
        NavigationStack {
            List {
                Section {
                    TextField("", text: $query)
                        .textFieldStyle(.roundedBorder)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                        .accessibilityLabel("Search")
                        .listRowInsets(EdgeInsets(top: 10, leading: 16, bottom: 10, trailing: 16))
                }

                if isSearching {
                    Section {
                        HStack(alignment: .center, spacing: 12) {
                            ProgressView()
                            Text("Fetching results…")
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                            Spacer(minLength: 0)
                        }
                        .padding(.vertical, 6)
                    }
                    .listRowInsets(EdgeInsets(top: 8, leading: 16, bottom: 8, trailing: 16))
                    .listRowBackground(Color(.secondarySystemGroupedBackground))
                }

                if let errorMessage {
                    Section {
                        Text(errorMessage)
                            .font(.footnote)
                            .foregroundStyle(.red)
                    }
                }

                if shouldShowNoVideosView {
                    Section {
                        ContentUnavailableView {
                            Label("No videos", systemImage: "play.rectangle.on.rectangle")
                        } description: {
                            Text(
                                trimmedQuery.isEmpty
                                    ? "Enter a search to see results."
                                    : "Nothing turned up for this search."
                            )
                        }
                        .frame(maxWidth: .infinity)
                        .listRowBackground(Color.clear)
                    }
                }

                if !results.isEmpty {
                    Section("Videos") {
                        ForEach(results) { item in
                            NavigationLink(value: item.videoId) {
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(item.title)
                                        .font(.body)
                                    Text(item.videoId)
                                        .font(.caption.monospaced())
                                        .foregroundStyle(.secondary)
                                }
                            }
                        }
                    }
                }
            }
            .animation(.easeInOut(duration: 0.2), value: isSearching)
            .navigationTitle("Search")
            .navigationDestination(for: String.self) { id in
                VideoDetailView(videoId: id)
            }
            .onAppear {
                guard !didRunInitialSearch else { return }
                didRunInitialSearch = true
                if !trimmedQuery.isEmpty {
                    scheduleDebouncedSearch()
                }
            }
            .onChange(of: query) { _, _ in
                scheduleDebouncedSearch()
            }
        }
    }

    private var trimmedQuery: String {
        query.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private var shouldShowNoVideosView: Bool {
        results.isEmpty && !isSearching && errorMessage == nil && hasCompletedASearch
    }

    private func scheduleDebouncedSearch() {
        debouncedSearchTask?.cancel()
        debouncedSearchTask = Task { @MainActor in
            try? await Task.sleep(nanoseconds: Self.debounceNanoseconds)
            guard !Task.isCancelled else { return }
            await runSearch()
        }
    }

    @MainActor
    private func runSearch() async {
        let q = trimmedQuery
        if q.isEmpty {
            results = []
            errorMessage = nil
            isSearching = false
            hasCompletedASearch = true
            return
        }

        isSearching = true
        errorMessage = nil
        defer { isSearching = false }

        do {
            let items = try await YouTubeDemoSession.service.searchVideos(
                query: q,
                cookies: ""
            )
            guard trimmedQuery == q else { return }
            results = items
            hasCompletedASearch = true
        } catch {
            guard trimmedQuery == q else { return }
            results = []
            if case YouTubeInnerTubeError.noVideoInSearchResults = error {
                errorMessage = nil
            } else {
                errorMessage = error.localizedDescription
            }
            hasCompletedASearch = true
        }
    }
}

#Preview {
    ContentView()
}
