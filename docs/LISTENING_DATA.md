# Listening data: definitions and limitations

ARC converts playback it observes into personal descriptive summaries. This is a measurement and data-processing system, not a statistical model of a listener's emotions or population-wide preferences.

## From observation to event

An observation contains a song reference, playback position, playing/seeking state and the current interface Focus setting. The production tracker maintains a session and accounts for short observed intervals.

| Decision | Current implementation | Interpretation |
| --- | --- | --- |
| Qualified event | At least 30 seconds of accumulated observed listening | A product inclusion rule, not a significance threshold |
| Continuous interval | At most 10 seconds between observations | A longer gap is not credited as listening |
| Pause | Previous playing interval is accumulated; paused intervals add no time | Paused wall-clock time is excluded |
| Long pause | Resuming after at least 30 minutes creates another session | A session boundary convention |
| Backward movement | A backstep greater than 8 seconds while playing and not marked seeking is treated as restart | Correct seeking-state observation matters |
| Date grouping | Captured local date from session start | A session spanning midnight remains attached to its starting date |
| Position-based completion | Maximum position is compared with duration | Reaching the end does not prove uninterrupted listening |

Observed time is accumulated from observation timestamps while the prior state is playing. A seek updates position without itself contributing the skipped song duration. This is still an observation-based approximation: an interval is attributed using the preceding observed state, and audio output or user attention is not independently measured.

Checkpoints preserve a stable event identity without crediting time after the last observation or splitting the live session. Event UUIDs are random; synthetic input can make the demo's summary deterministic without making production UUIDs deterministic.

## Identity and grouping

Track identity prefers a catalog identifier, then a library identifier, then normalized artist and title. Album identity prefers a catalog album identifier, with normalized artist and album as a fallback.

Fallback metadata is useful but can merge distinct releases or recordings with matching text. The demo uses explicitly synthetic identifiers that cannot be played through Apple Music.

For each captured local date, the selected production builder:

1. Keeps qualified events.
2. Orders those events by start time.
3. Sums observed seconds and counts distinct tracks and known album identities.
4. Counts Moment links.
5. Computes the duration-weighted interface Focus value.
6. Uses the longest individual event as the representative track.

The daily card's artwork selection is a separate rule: sum all qualified listening for each album, select the greatest total, and break ties by album identity. Missing artwork for that winning album does not substitute a less-played album. The included function expects already-qualified events, as it does in the app.

## Weighted interface Focus

For events with listening durations t_i and event-level mean Focus values f_i:

~~~math
\bar f = \frac{\sum_i t_i f_i}{\sum_i t_i}.
~~~

Focus is the user's presentation setting. It is not measured attention, concentration, affect or engagement. Weighting describes how the interface was set during observed playback; it does not validate a psychological construct.

## Statistical limitations

- **Incomplete coverage:** ARC does not import complete Apple Music history or observe listening in every other app.
- **Selection:** records reflect when someone chooses to use ARC and which observations are available.
- **Informative gaps:** suspension, interruption or network/device conditions can affect coverage; missing time cannot be assumed random.
- **Threshold effects:** a 29-second event and a 30-second event enter summaries differently. The example tests that boundary but does not establish that 30 seconds is optimal.
- **Dependent observations:** repeated sessions from one listener are not independent samples of a population.
- **Historical dates:** local-date labels reflect source-session context, not a later regrouping into the viewer's current timezone.
- **Descriptive rankings:** longer recorded listening is an aggregation outcome, not proof of preference, satisfaction or causality.

The example does not estimate confidence intervals, fit predictive models, test population hypotheses or infer emotions. A threshold-sensitivity study could be a separate future analysis, but no such study is claimed here.

## Reproduce the example

[Run the Swift package](../examples/listening-data/README.md) to convert a synthetic observation fixture into daily summaries. Its tests cover time accounting, qualification boundaries, checkpoint identity, session transitions and aggregation outcomes. The fixture is deliberately small and authored to exercise behavior; it is not a user study or evidence of real-world usage.
