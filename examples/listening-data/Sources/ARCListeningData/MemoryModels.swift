import Foundation

nonisolated enum MemoryProvider: String, Codable, Equatable, Hashable, Sendable {
    case appleMusic = "apple-music"
}

nonisolated struct MemoryTrack: Codable, Equatable, Hashable, Sendable {
    var id: String
    var catalogID: String
    var albumCatalogID: String
    var type: String
    var title: String
    var artist: String
    var album: String
    var artworkURL: URL?
    var duration: TimeInterval

    /// Memory renders through a file/HTTP image loader, not MusicKit's transient
    /// artwork transport. Preserve downloadable original sources only.
    static func usableArtworkURL(_ url: URL?) -> URL? {
        guard let url, ["https", "http", "file"].contains(url.scheme?.lowercased() ?? "") else { return nil }
        return url
    }

    var identity: String {
        if !catalogID.isEmpty { return "catalog:\(catalogID)" }
        if !id.isEmpty { return "id:\(id)" }
        return "metadata:\(artist.arcMemoryNormalized)\u{0}\(title.arcMemoryNormalized)"
    }

    var albumIdentity: String? {
        if !albumCatalogID.isEmpty { return "catalog:\(albumCatalogID)" }
        guard !album.isEmpty else { return nil }
        return "metadata:\(artist.arcMemoryNormalized)\u{0}\(album.arcMemoryNormalized)"
    }
}

nonisolated struct ListeningMomentLink: Codable, Equatable, Hashable, Sendable {
    let id: UUID
    let playbackPosition: TimeInterval
    let capturedAt: Date
}

nonisolated enum ListeningOutcome: String, Codable, Equatable, Hashable, Sendable {
    case completed
    case skipped
    case stopped
    case trackChanged = "track-changed"
    case restarted
    case appTerminated = "app-terminated"
}

nonisolated enum MemoryPresentation: String, Codable, Equatable, Hashable, Sendable {
    case ambient
    case balanced
    case focus

    init(focus: Double) {
        if focus < 50 { self = .ambient }
        else if focus < 70 { self = .balanced }
        else { self = .focus }
    }
}

nonisolated struct ListeningFocusSummary: Codable, Equatable, Sendable {
    let start: Double
    let end: Double
    let minimum: Double
    let maximum: Double
    let average: Double
    let presentation: MemoryPresentation
}

nonisolated struct ListeningEvent: Identifiable, Codable, Equatable, Sendable {
    let schemaVersion: Int
    let id: UUID
    let source: String
    let provider: MemoryProvider
    var track: MemoryTrack
    let startedAt: Date
    let endedAt: Date
    let localDate: String
    let weekday: String
    let localHour: Int
    let timeZone: String
    let timezoneOffsetMinutes: Int
    let wallClockSeconds: TimeInterval
    let listenedSeconds: TimeInterval
    let startPlaybackPosition: TimeInterval
    let endPlaybackPosition: TimeInterval
    let maxPlaybackPosition: TimeInterval
    let completionRatio: Double
    let qualified: Bool
    let outcome: ListeningOutcome
    let pauseCount: Int
    let focus: ListeningFocusSummary
    let moments: [ListeningMomentLink]
}

nonisolated struct MemoryPlaybackObservation: Equatable, Sendable {
    var track: MemoryTrack?
    var playbackTime: TimeInterval
    var duration: TimeInterval
    var isPlaying: Bool
    var isSeeking: Bool
    var focus: Double
    var provider: MemoryProvider = .appleMusic
}

extension String {
    nonisolated fileprivate var arcMemoryNormalized: String {
        folding(
            options: [.caseInsensitive, .diacriticInsensitive, .widthInsensitive],
            locale: Locale(identifier: "en_US_POSIX")
        )
        .split(whereSeparator: \.isWhitespace)
        .joined(separator: " ")
        .trimmingCharacters(in: .whitespacesAndNewlines)
    }
}
