import Foundation
import XCTest
@testable import ARCListeningData

@MainActor
final class ListeningDataTests: XCTestCase {
    let origin = ISO8601DateFormatter().date(from: "2026-11-20T20:00:00Z")!

    func track(_ id: String = "A", album: String = "One", artwork: URL? = nil) -> MemoryTrack {
        MemoryTrack(
            id: "synthetic-track-\(id)", catalogID: "",
            albumCatalogID: "synthetic-album-\(album)", type: "synthetic",
            title: "Example Song \(id)", artist: "Synthetic Artist",
            album: "Example Album \(album)", artworkURL: artwork, duration: 600
        )
    }

    func tracker(timeZone: String = "UTC") -> ListeningSessionTracker {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: timeZone)!
        return ListeningSessionTracker(calendar: calendar)
    }

    @discardableResult
    func observe(
        _ tracker: ListeningSessionTracker, _ seconds: Double,
        position: Double? = nil, playing: Bool = true, seeking: Bool = false,
        focus: Double = 50, item: MemoryTrack? = nil, start: Date? = nil
    ) async -> [ListeningEvent] {
        await tracker.sync(
            MemoryPlaybackObservation(
                track: item ?? track(), playbackTime: position ?? seconds, duration: 600,
                isPlaying: playing, isSeeking: seeking, focus: focus
            ),
            at: (start ?? origin).addingTimeInterval(seconds)
        )
    }

    func finalized(seconds: Int, start: Date? = nil, timeZone: String = "UTC") async throws -> ListeningEvent {
        let tracker = tracker(timeZone: timeZone)
        for second in stride(from: 0, through: seconds, by: 1) {
            await observe(tracker, Double(second), start: start)
        }
        let event = await tracker.finish(at: (start ?? origin).addingTimeInterval(Double(seconds)))
        return try XCTUnwrap(event)
    }

    func event(
        _ id: Int, seconds: Double, item: MemoryTrack? = nil,
        date: String = "2026-11-20", qualified: Bool = true,
        focus: Double = 50, moments: [ListeningMomentLink] = []
    ) -> ListeningEvent {
        let start = origin.addingTimeInterval(Double(id) * 1000)
        return ListeningEvent(
            schemaVersion: 1,
            id: UUID(uuidString: String(format: "00000000-0000-0000-0000-%012d", id))!,
            source: "synthetic-showcase", provider: .appleMusic, track: item ?? track(),
            startedAt: start, endedAt: start.addingTimeInterval(seconds),
            localDate: date, weekday: "Friday", localHour: 20, timeZone: "UTC",
            timezoneOffsetMinutes: 0, wallClockSeconds: seconds,
            listenedSeconds: seconds, startPlaybackPosition: 0,
            endPlaybackPosition: seconds, maxPlaybackPosition: seconds,
            completionRatio: seconds / 600, qualified: qualified, outcome: .stopped,
            pauseCount: 0,
            focus: ListeningFocusSummary(
                start: focus, end: focus, minimum: focus, maximum: focus,
                average: focus, presentation: MemoryPresentation(focus: focus)
            ),
            moments: moments
        )
    }

    func testQualificationBoundary() async throws {
        let short = try await finalized(seconds: 29)
        let qualified = try await finalized(seconds: 30)
        XCTAssertFalse(short.qualified)
        XCTAssertEqual(short.outcome, .skipped)
        XCTAssertTrue(qualified.qualified)
        XCTAssertEqual(qualified.listenedSeconds, 30, accuracy: 0.001)
    }

    func testPauseDoesNotAccumulateWallClockTime() async throws {
        let tracker = tracker()
        await observe(tracker, 0)
        await observe(tracker, 10, playing: false)
        await observe(tracker, 20, position: 10, playing: false)
        await observe(tracker, 25, position: 10)
        await observe(tracker, 35, position: 20, playing: false)
        let result = await tracker.finish(at: origin.addingTimeInterval(35))
        let event = try XCTUnwrap(result)
        XCTAssertEqual(event.listenedSeconds, 20, accuracy: 0.001)
        XCTAssertEqual(event.wallClockSeconds, 35, accuracy: 0.001)
        XCTAssertEqual(event.pauseCount, 2)
    }

    func testLongObservationGapIsNotCredited() async throws {
        let tracker = tracker()
        await observe(tracker, 0)
        await observe(tracker, 10)
        await observe(tracker, 70)
        await observe(tracker, 80, playing: false)
        let result = await tracker.finish(at: origin.addingTimeInterval(80))
        XCTAssertEqual(try XCTUnwrap(result).listenedSeconds, 20, accuracy: 0.001)
    }

    func testSeekDoesNotCreditSkippedPositionOrSplitTheSession() async throws {
        let tracker = tracker()
        await observe(tracker, 0)
        await observe(tracker, 10)
        let beforeResult = await tracker.checkpoint()
        let before = try XCTUnwrap(beforeResult)
        let jump = await observe(tracker, 20, position: 200, seeking: true)
        XCTAssertTrue(jump.isEmpty)
        let backward = await observe(tracker, 25, position: 50, seeking: true)
        XCTAssertTrue(backward.isEmpty)
        await observe(tracker, 30, position: 55, playing: false)
        let result = await tracker.finish(at: origin.addingTimeInterval(30))
        let event = try XCTUnwrap(result)
        XCTAssertEqual(event.id, before.id)
        XCTAssertEqual(event.listenedSeconds, 30, accuracy: 0.001)
        XCTAssertEqual(event.maxPlaybackPosition, 200)
        XCTAssertEqual(event.endPlaybackPosition, 55)
    }

    func testCheckpointKeepsIdentityAndDoesNotCreditLaterTime() async throws {
        let tracker = tracker()
        await observe(tracker, 0)
        await observe(tracker, 10)
        let firstResult = await tracker.checkpoint()
        let secondResult = await tracker.checkpoint()
        let first = try XCTUnwrap(firstResult)
        let second = try XCTUnwrap(secondResult)
        XCTAssertEqual(first.id, second.id)
        XCTAssertEqual(first.listenedSeconds, 10)
        XCTAssertEqual(second.endedAt, origin.addingTimeInterval(10))
        await observe(tracker, 20)
        let finished = await tracker.finish(at: origin.addingTimeInterval(20))
        let final = try XCTUnwrap(finished)
        XCTAssertEqual(final.id, first.id)
        XCTAssertEqual(final.listenedSeconds, 20)
    }

    func testTrackChangeEmitsPreviousEventAndStartsNewIdentity() async throws {
        let tracker = tracker()
        await observe(tracker, 0)
        await observe(tracker, 10)
        let emitted = await observe(tracker, 20, position: 0, item: track("B"))
        XCTAssertEqual(emitted.count, 1)
        XCTAssertEqual(emitted.first?.track.title, "Example Song A")
        XCTAssertEqual(emitted.first?.listenedSeconds, 20)
        await observe(tracker, 30, position: 10, item: track("B"))
        let result = await tracker.finish(at: origin.addingTimeInterval(30))
        let next = try XCTUnwrap(result)
        XCTAssertNotEqual(emitted.first?.id, next.id)
        XCTAssertEqual(next.listenedSeconds, 10)
        XCTAssertEqual(next.track.title, "Example Song B")
    }

    func testUnflaggedBackwardJumpIsRestart() async throws {
        let tracker = tracker()
        await observe(tracker, 0)
        await observe(tracker, 10)
        let emitted = await observe(tracker, 20, position: 0)
        XCTAssertEqual(emitted.count, 1)
        XCTAssertEqual(emitted.first?.listenedSeconds, 20)
        let result = await tracker.checkpoint()
        XCTAssertEqual(try XCTUnwrap(result).listenedSeconds, 0)
        XCTAssertNotEqual(result?.id, emitted.first?.id)
    }

    func testLongPauseSplitsAtResume() async throws {
        let tracker = tracker()
        await observe(tracker, 0)
        await observe(tracker, 10)
        await observe(tracker, 20)
        await observe(tracker, 30, playing: false)
        let emitted = await observe(tracker, 1830, position: 30)
        XCTAssertEqual(emitted.count, 1)
        XCTAssertEqual(emitted.first?.listenedSeconds, 30)
        await observe(tracker, 1840, position: 40, playing: false)
        let result = await tracker.finish(at: origin.addingTimeInterval(1840))
        XCTAssertEqual(try XCTUnwrap(result).listenedSeconds, 10)
    }

    func testLateArtworkHydrationPreservesSessionIdentity() async throws {
        let tracker = tracker()
        await observe(tracker, 0)
        let beforeResult = await tracker.checkpoint()
        let before = try XCTUnwrap(beforeResult)
        let url = URL(string: "https://example.invalid/synthetic-cover.jpg")!
        await observe(tracker, 10, item: track(artwork: url))
        let afterResult = await tracker.checkpoint()
        let after = try XCTUnwrap(afterResult)
        XCTAssertEqual(after.id, before.id)
        XCTAssertEqual(after.track.artworkURL, url)
        XCTAssertEqual(after.listenedSeconds, 10)
    }

    func testLocalDateUsesSourceTimezoneAtSessionStart() async throws {
        let start = ISO8601DateFormatter().date(from: "2026-11-20T00:30:00Z")!
        let utc = try await finalized(seconds: 30, start: start, timeZone: "UTC")
        let pacific = try await finalized(seconds: 30, start: start, timeZone: "America/Los_Angeles")
        XCTAssertEqual(utc.localDate, "2026-11-20")
        XCTAssertEqual(pacific.localDate, "2026-11-19")
        XCTAssertEqual(pacific.timezoneOffsetMinutes, -480)
    }

    func testMidnightDoesNotRegroupOneEventAcrossDates() async throws {
        let start = ISO8601DateFormatter().date(from: "2026-11-20T23:59:50Z")!
        let result = try await finalized(seconds: 40, start: start)
        XCTAssertEqual(result.localDate, "2026-11-20")
        XCTAssertEqual(MemoryBuilders.listeningDays(from: [result]).map(\.localDate), ["2026-11-20"])
        XCTAssertEqual(result.listenedSeconds, 40)
    }

    func testDailySummaryFiltersAndWeightsByObservedDuration() async throws {
        let link = ListeningMomentLink(
            id: UUID(uuidString: "10000000-0000-0000-0000-000000000001")!,
            playbackPosition: 10, capturedAt: origin
        )
        let events = [
            event(1, seconds: 60, item: track("A"), focus: 20, moments: [link]),
            event(2, seconds: 120, item: track("B"), focus: 80),
            event(3, seconds: 20, item: track("C", album: "Two"), qualified: false)
        ]
        let day = try XCTUnwrap(MemoryBuilders.listeningDays(from: events).first)
        XCTAssertEqual(day.listenedSeconds, 180)
        XCTAssertEqual(day.uniqueTrackCount, 2)
        XCTAssertEqual(day.albumCount, 1)
        XCTAssertEqual(day.momentCount, 1)
        XCTAssertEqual(day.focusAverage, 60, accuracy: 0.001)
        XCTAssertEqual(day.representativeTrack.title, "Example Song B")
    }

    func testDailySummaryOrderingAndEmptyInput() async {
        XCTAssertTrue(MemoryBuilders.listeningDays(from: []).isEmpty)
        let days = MemoryBuilders.listeningDays(from: [
            event(2, seconds: 30, date: "2026-11-20"),
            event(1, seconds: 30, date: "2026-11-20"),
            event(3, seconds: 30, date: "2026-11-21")
        ])
        XCTAssertEqual(days.map(\.localDate), ["2026-11-21", "2026-11-20"])
        XCTAssertEqual(days[1].events.map(\.id), [
            event(1, seconds: 30).id, event(2, seconds: 30).id
        ])
    }

    func testCardArtworkRanksTotalAlbumTimeRatherThanLongestSong() async throws {
        let a = URL(string: "https://example.invalid/album-a.jpg")!
        let b = URL(string: "https://example.invalid/album-b.jpg")!
        let events = [
            event(1, seconds: 40, item: track("A", album: "A", artwork: a)),
            event(2, seconds: 40, item: track("B", album: "A", artwork: a)),
            event(3, seconds: 70, item: track("C", album: "B", artwork: b))
        ]
        let day = try XCTUnwrap(MemoryBuilders.listeningDays(from: events).first)
        XCTAssertEqual(day.representativeTrack.title, "Example Song C")
        XCTAssertEqual(day.longestPlayedAlbumArtworkURL, a)
    }

    func testMissingWinningArtworkDoesNotSubstituteAnotherAlbum() async {
        let b = URL(string: "https://example.invalid/album-b.jpg")!
        let events = [
            event(1, seconds: 90, item: track("A", album: "A")),
            event(2, seconds: 60, item: track("B", album: "B", artwork: b))
        ]
        XCTAssertNil(MemoryBuilders.longestPlayedAlbumArtworkURL(in: events))
    }

    func testEqualAlbumTotalsUseIdentityTieBreakRegardlessOfInputOrder() async {
        let a = URL(string: "https://example.invalid/album-a.jpg")!
        let b = URL(string: "https://example.invalid/album-b.jpg")!
        let events = [
            event(1, seconds: 60, item: track("B", album: "B", artwork: b)),
            event(2, seconds: 60, item: track("A", album: "A", artwork: a))
        ]
        XCTAssertEqual(MemoryBuilders.longestPlayedAlbumArtworkURL(in: events), a)
        XCTAssertEqual(MemoryBuilders.longestPlayedAlbumArtworkURL(in: events.reversed()), a)
    }

    func testIdentityPrefersCatalogThenLibraryThenNormalizedMetadata() async {
        var a = track("A")
        var b = track("B")
        a.catalogID = "synthetic-catalog-shared"
        b.catalogID = a.catalogID
        XCTAssertEqual(a.identity, b.identity)
        a.catalogID = ""
        b.catalogID = ""
        XCTAssertNotEqual(a.identity, b.identity)
        a.id = ""
        b.id = ""
        a.artist = "  Écho  "
        b.artist = "echo"
        a.title = " Night   Song "
        b.title = "night song"
        XCTAssertEqual(a.identity, b.identity)
    }

    func testBundledSyntheticReportIsRepeatable() async throws {
        let first = try await ListeningDataDemo.report()
        let second = try await ListeningDataDemo.report()
        XCTAssertEqual(first, second)
        XCTAssertTrue(first.contains("Qualified events (>=30 observed seconds): 3"))
        XCTAssertTrue(first.contains("Qualified observed seconds: 210.00"))
        XCTAssertTrue(first.contains("interface-focus=60.00"))
    }
}
