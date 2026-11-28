import Foundation

nonisolated struct ListeningDay: Identifiable, Equatable, Sendable {
    let id: String
    let localDate: String
    let events: [ListeningEvent]
    let listenedSeconds: TimeInterval
    let albumCount: Int
    let uniqueTrackCount: Int
    let momentCount: Int
    let focusAverage: Double
    let representativeTrack: MemoryTrack

    /// Card-only selection. Sum every qualified play of the same album rather
    /// than choosing the longest individual song/session. Other day surfaces
    /// retain their existing representative track and complete event list.
    var longestPlayedAlbumArtworkURL: URL? {
        MemoryBuilders.longestPlayedAlbumArtworkURL(in: events)
    }
}

nonisolated enum MemoryBuilders {
    static func longestPlayedAlbumArtworkURL(in events: [ListeningEvent]) -> URL? {
        let albums = Dictionary(grouping: events.filter { $0.track.albumIdentity != nil }) {
            $0.track.albumIdentity!
        }
        let ranked = albums.map { identity, plays in
            (identity: identity, seconds: plays.reduce(0) { $0 + $1.listenedSeconds })
        }.sorted {
            if $0.seconds != $1.seconds { return $0.seconds > $1.seconds }
            return $0.identity < $1.identity
        }
        guard let winner = ranked.first, let plays = albums[winner.identity] else { return nil }
        // Missing artwork never substitutes a different, less-played album.
        return plays.sorted {
            if $0.startedAt != $1.startedAt { return $0.startedAt > $1.startedAt }
            return $0.id.uuidString < $1.id.uuidString
        }.compactMap(\.track.artworkURL).first
    }

    static func listeningDays(from events: [ListeningEvent]) -> [ListeningDay] {
        Dictionary(grouping: qualified(events), by: \.localDate)
            .map { localDate, dayEvents in
                let ordered = dayEvents.sorted { $0.startedAt < $1.startedAt }
                let seconds = ordered.reduce(0) { $0 + $1.listenedSeconds }
                let representative = ordered.max { $0.listenedSeconds < $1.listenedSeconds }!
                return ListeningDay(
                    id: "day-\(localDate)",
                    localDate: localDate,
                    events: ordered,
                    listenedSeconds: seconds,
                    albumCount: Set(ordered.compactMap(\.track.albumIdentity)).count,
                    uniqueTrackCount: Set(ordered.map(\.track.identity)).count,
                    momentCount: ordered.reduce(0) { $0 + $1.moments.count },
                    focusAverage: weightedFocus(ordered),
                    representativeTrack: representative.track
                )
            }
            .sorted { $0.localDate > $1.localDate }
    }

    private static func qualified(_ events: [ListeningEvent]) -> [ListeningEvent] {
        events.filter { $0.qualified }
    }

    private static func weightedFocus(_ events: [ListeningEvent]) -> Double {
        let seconds = events.reduce(0) { $0 + $1.listenedSeconds }
        guard seconds > 0 else { return events.first?.focus.average ?? 0 }
        return events.reduce(0) { $0 + $1.focus.average * $1.listenedSeconds } / seconds
    }
}
