import Foundation

actor ListeningSessionTracker {
    static let minimumQualifiedSeconds: TimeInterval = 30
    static let inactivitySplit: TimeInterval = 30 * 60
    static let restartBackstep: TimeInterval = 8
    static let maximumContinuousObservationGap: TimeInterval = 10

    private struct Session: Sendable {
        let id: UUID
        let identity: String
        var track: MemoryTrack
        let provider: MemoryProvider
        let startedAt: Date
        let localDate: String
        let weekday: String
        let localHour: Int
        let timeZone: String
        let timezoneOffsetMinutes: Int
        let startPlaybackPosition: TimeInterval
        var endPlaybackPosition: TimeInterval
        var maxPlaybackPosition: TimeInterval
        var listenedSeconds: TimeInterval
        var lastSyncAt: Date
        var lastPlaybackTime: TimeInterval
        var wasPlaying: Bool
        var pausedAt: Date?
        var pauseCount: Int
        let focusStart: Double
        var focusEnd: Double
        var focusMinimum: Double
        var focusMaximum: Double
        var focusWeightedTotal: Double
        var focusWeightedSeconds: TimeInterval
        var moments: [ListeningMomentLink]
    }

    private let minimumQualifiedSeconds: TimeInterval
    private let inactivitySplit: TimeInterval
    private let calendar: Calendar
    private var session: Session?

    init(
        minimumQualifiedSeconds: TimeInterval = ListeningSessionTracker.minimumQualifiedSeconds,
        inactivitySplit: TimeInterval = ListeningSessionTracker.inactivitySplit,
        calendar: Calendar = .autoupdatingCurrent
    ) {
        self.minimumQualifiedSeconds = minimumQualifiedSeconds
        self.inactivitySplit = inactivitySplit
        self.calendar = calendar
    }

    /// Synchronizes one player observation. Zero, one, or two events can be
    /// emitted: a previous session may finish and a new one may begin in the
    /// same observation. Seeking updates position but never splits a session.
    func sync(_ observation: MemoryPlaybackObservation, at timestamp: Date = Date()) -> [ListeningEvent] {
        var finalized: [ListeningEvent] = []
        let identity = observation.track?.identity ?? ""
        let playbackTime = observation.playbackTime.arcMemoryNonnegative
        let focus = observation.focus.arcMemoryClamped(to: 0...100)

        accumulate(to: timestamp)

        if let active = session, identity != active.identity {
            if let event = finalize(.trackChanged, at: timestamp, accumulateFirst: false) {
                finalized.append(event)
            }
        }

        if let active = session,
           let pausedAt = active.pausedAt,
           observation.isPlaying,
           timestamp.timeIntervalSince(pausedAt) >= inactivitySplit,
           let event = finalize(.stopped, at: timestamp, accumulateFirst: false) {
            finalized.append(event)
        }

        let restarted = session.map { active in
            active.identity == identity
                && observation.isPlaying
                && !observation.isSeeking
                && active.lastPlaybackTime > Self.restartBackstep
                && playbackTime < active.lastPlaybackTime - Self.restartBackstep
        } ?? false
        if restarted,
           let event = finalize(.restarted, at: timestamp, accumulateFirst: false) {
            finalized.append(event)
        }

        if session == nil, observation.isPlaying, let track = observation.track, !identity.isEmpty {
            start(observation, track: track, timestamp: timestamp)
        }
        guard var active = session else { return finalized }

        if active.wasPlaying && !observation.isPlaying {
            active.pauseCount += 1
            active.pausedAt = timestamp
        } else if !active.wasPlaying && observation.isPlaying {
            active.pausedAt = nil
        }

        active.wasPlaying = observation.isPlaying
        active.lastSyncAt = timestamp
        active.lastPlaybackTime = playbackTime
        active.endPlaybackPosition = playbackTime
        active.maxPlaybackPosition = max(active.maxPlaybackPosition, playbackTime)
        active.track.duration = max(active.track.duration, observation.duration.arcMemoryNonnegative)
        // Late queue hydration enriches the same event, without restarting it or
        // changing its identity, observed time, or saved playback positions.
        if let track = observation.track, track.identity == active.identity,
           let artwork = MemoryTrack.usableArtworkURL(track.artworkURL) {
            active.track.artworkURL = artwork
        }
        active.focusEnd = focus
        active.focusMinimum = min(active.focusMinimum, focus)
        active.focusMaximum = max(active.focusMaximum, focus)
        session = active
        return finalized
    }

    func recordMoment(id: UUID, playbackPosition: TimeInterval, at timestamp: Date = Date()) {
        guard var active = session, !active.moments.contains(where: { $0.id == id }) else { return }
        active.moments.append(
            ListeningMomentLink(
                id: id,
                playbackPosition: playbackPosition.arcMemoryNonnegative,
                capturedAt: timestamp
            )
        )
        session = active
    }

    func finish(
        reason: ListeningOutcome = .stopped,
        at timestamp: Date = Date()
    ) -> ListeningEvent? {
        finalize(reason, at: timestamp, accumulateFirst: true)
    }

    /// A recoverable copy through the last observed timestamp, never invented
    /// elapsed time and never a split of the active session.
    func checkpoint() -> ListeningEvent? {
        guard let active = session else { return nil }
        let result = finalize(.appTerminated, at: active.lastSyncAt, accumulateFirst: false)
        session = active
        return result
    }

    private func start(
        _ observation: MemoryPlaybackObservation,
        track: MemoryTrack,
        timestamp: Date
    ) {
        let playbackTime = observation.playbackTime.arcMemoryNonnegative
        let focus = observation.focus.arcMemoryClamped(to: 0...100)
        let context = localContext(for: timestamp)
        var normalizedTrack = track
        normalizedTrack.duration = max(track.duration, observation.duration.arcMemoryNonnegative)
        session = Session(
            id: UUID(),
            identity: normalizedTrack.identity,
            track: normalizedTrack,
            provider: observation.provider,
            startedAt: timestamp,
            localDate: context.localDate,
            weekday: context.weekday,
            localHour: context.hour,
            timeZone: context.timeZone,
            timezoneOffsetMinutes: context.offsetMinutes,
            startPlaybackPosition: playbackTime,
            endPlaybackPosition: playbackTime,
            maxPlaybackPosition: playbackTime,
            listenedSeconds: 0,
            lastSyncAt: timestamp,
            lastPlaybackTime: playbackTime,
            wasPlaying: true,
            pausedAt: nil,
            pauseCount: 0,
            focusStart: focus,
            focusEnd: focus,
            focusMinimum: focus,
            focusMaximum: focus,
            focusWeightedTotal: 0,
            focusWeightedSeconds: 0,
            moments: []
        )
    }

    private func accumulate(to timestamp: Date) {
        guard var active = session else { return }
        let elapsed = max(0, timestamp.timeIntervalSince(active.lastSyncAt))
        // Player observations normally arrive several times per second. A much
        // larger gap means the app or device was suspended; wall-clock sleep
        // must never be credited as listening time.
        if active.wasPlaying,
           elapsed > 0,
           elapsed <= Self.maximumContinuousObservationGap {
            active.listenedSeconds += elapsed
            active.focusWeightedTotal += active.focusEnd * elapsed
            active.focusWeightedSeconds += elapsed
        }
        active.lastSyncAt = timestamp
        session = active
    }

    private func finalize(
        _ reason: ListeningOutcome,
        at timestamp: Date,
        accumulateFirst: Bool
    ) -> ListeningEvent? {
        if accumulateFirst { accumulate(to: timestamp) }
        guard let active = session else { return nil }
        session = nil

        let duration = active.track.duration.arcMemoryNonnegative
        let completionRatio = duration > 0
            ? (active.maxPlaybackPosition / duration).arcMemoryClamped(to: 0...1)
            : 0
        let qualified = active.listenedSeconds >= minimumQualifiedSeconds
        let effectivelyCompleted = completionRatio >= 0.9
            || (duration > 0 && duration - active.maxPlaybackPosition <= 10)

        let outcome: ListeningOutcome
        if effectivelyCompleted {
            outcome = .completed
        } else if !qualified && [.trackChanged, .restarted, .stopped].contains(reason) {
            outcome = .skipped
        } else {
            outcome = reason
        }

        let focusAverage = active.focusWeightedSeconds > 0
            ? active.focusWeightedTotal / active.focusWeightedSeconds
            : active.focusStart
        let roundedAverage = focusAverage.arcMemoryRounded(places: 2)

        return ListeningEvent(
            schemaVersion: 1,
            id: active.id,
            source: "arc-device",
            provider: active.provider,
            track: active.track,
            startedAt: active.startedAt,
            endedAt: timestamp,
            localDate: active.localDate,
            weekday: active.weekday,
            localHour: active.localHour,
            timeZone: active.timeZone,
            timezoneOffsetMinutes: active.timezoneOffsetMinutes,
            wallClockSeconds: max(0, timestamp.timeIntervalSince(active.startedAt)).arcMemoryRounded(places: 3),
            listenedSeconds: active.listenedSeconds.arcMemoryRounded(places: 3),
            startPlaybackPosition: active.startPlaybackPosition.arcMemoryRounded(places: 3),
            endPlaybackPosition: active.endPlaybackPosition.arcMemoryRounded(places: 3),
            maxPlaybackPosition: active.maxPlaybackPosition.arcMemoryRounded(places: 3),
            completionRatio: completionRatio.arcMemoryRounded(places: 4),
            qualified: qualified,
            outcome: outcome,
            pauseCount: active.pauseCount,
            focus: ListeningFocusSummary(
                start: active.focusStart.rounded(),
                end: active.focusEnd.rounded(),
                minimum: active.focusMinimum.rounded(),
                maximum: active.focusMaximum.rounded(),
                average: roundedAverage,
                presentation: MemoryPresentation(focus: roundedAverage)
            ),
            moments: active.moments
        )
    }

    private func localContext(for date: Date) -> (
        localDate: String,
        weekday: String,
        hour: Int,
        timeZone: String,
        offsetMinutes: Int
    ) {
        let components = calendar.dateComponents([.year, .month, .day, .hour, .weekday], from: date)
        let localDate = String(
            format: "%04d-%02d-%02d",
            components.year ?? 0,
            components.month ?? 0,
            components.day ?? 0
        )
        let weekdays = calendar.weekdaySymbols
        let weekdayIndex = max(0, min(weekdays.count - 1, (components.weekday ?? 1) - 1))
        let timeZone = calendar.timeZone
        return (
            localDate,
            weekdays[weekdayIndex],
            components.hour ?? 0,
            timeZone.identifier,
            timeZone.secondsFromGMT(for: date) / 60
        )
    }
}

extension Double {
    nonisolated fileprivate var arcMemoryNonnegative: Double { isFinite ? max(0, self) : 0 }

    nonisolated fileprivate func arcMemoryClamped(to range: ClosedRange<Double>) -> Double {
        guard isFinite else { return range.lowerBound }
        return min(range.upperBound, max(range.lowerBound, self))
    }

    nonisolated fileprivate func arcMemoryRounded(places: Int) -> Double {
        let scale = pow(10, Double(places))
        return (self * scale).rounded() / scale
    }
}
