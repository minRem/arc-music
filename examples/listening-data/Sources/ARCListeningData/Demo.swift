import Foundation

/// Showcase-only input. These are deliberately fictitious observations, not
/// playable catalog IDs or exported user Memory.
struct SyntheticFixture: Decodable {
    let description: String
    let sessions: [SyntheticSession]
}

struct SyntheticSession: Decodable {
    let name: String
    let trackID: String
    let albumID: String
    let title: String
    let artist: String
    let album: String
    let timeZone: String
    let samples: [SyntheticSample]
}

struct SyntheticSample: Decodable {
    let at: Date
    let position: Double
    let playing: Bool
    let seeking: Bool
    let focus: Double
}

struct SyntheticRun {
    let sessionCount: Int
    let events: [ListeningEvent]
}

/// A wrapper for the public example only. It does not run inside ARC.
public enum ListeningDataDemo {
    static func runFixture(_ data: Data) async throws -> SyntheticRun {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        let fixture = try decoder.decode(SyntheticFixture.self, from: data)
        var events: [ListeningEvent] = []
        for session in fixture.sessions {
            guard let timeZone = TimeZone(identifier: session.timeZone),
                  !session.samples.isEmpty else {
                throw DemoError.invalidSession
            }
            var calendar = Calendar(identifier: .gregorian)
            calendar.timeZone = timeZone
            let tracker = ListeningSessionTracker(calendar: calendar)
            let track = MemoryTrack(
                id: session.trackID, catalogID: "", albumCatalogID: session.albumID,
                type: "synthetic", title: session.title, artist: session.artist,
                album: session.album, artworkURL: nil, duration: 600
            )
            for sample in session.samples {
                let observation = MemoryPlaybackObservation(
                    track: track, playbackTime: sample.position, duration: 600,
                    isPlaying: sample.playing, isSeeking: sample.seeking,
                    focus: sample.focus
                )
                events += await tracker.sync(observation, at: sample.at)
            }
            if let last = session.samples.last,
               let event = await tracker.finish(at: last.at) {
                events.append(event)
            }
        }
        return SyntheticRun(sessionCount: fixture.sessions.count, events: events)
    }

    public static func report() async throws -> String {
        guard let url = Bundle.module.url(
            forResource: "synthetic-observations", withExtension: "json"
        ) else {
            throw DemoError.fixtureMissing
        }
        let result = try await runFixture(Data(contentsOf: url))
        let qualified = result.events.filter { $0.qualified }
        let days = MemoryBuilders.listeningDays(from: result.events)
        func number(_ value: Double) -> String {
            String(format: "%.2f", locale: Locale(identifier: "en_US_POSIX"), value)
        }
        var lines = [
            "ARC Music | synthetic listening-data demonstration",
            "Input sessions: \(result.sessionCount)",
            "Finalized events: \(result.events.count)",
            "Qualified events (>=30 observed seconds): \(qualified.count)",
            "Qualified observed seconds: \(number(qualified.reduce(0) { $0 + $1.listenedSeconds }))",
            "Daily summaries (newest first):"
        ]
        for day in days {
            lines.append(
                "\(day.localDate) | seconds=\(number(day.listenedSeconds))" +
                " | tracks=\(day.uniqueTrackCount) | albums=\(day.albumCount)" +
                " | interface-focus=\(number(day.focusAverage))"
            )
        }
        lines.append("Synthetic input only; no Apple Music access or real listening history.")
        return lines.joined(separator: "\n") + "\n"
    }

    enum DemoError: Error {
        case fixtureMissing
        case invalidSession
    }
}
