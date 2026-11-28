# Listening-data example

A dependency-free Swift package containing selected ARC production logic, plus a small showcase-only wrapper, synthetic observations and tests. It runs without Apple Music, app entitlements, audio, network access or access to ARC's local data.

## Run

Install Swift 6.2 or later on macOS 15+ or a supported Linux system, then run from this directory:

~~~sh
swift test
swift run arc-listening-demo
~~~

To compare the supplied demonstration with its expected output:

~~~sh
swift run arc-listening-demo > /tmp/arc-listening-demo.txt
diff -u expected-output.txt /tmp/arc-listening-demo.txt
~~~

## What runs

Four synthetic observation streams go through the production ListeningSessionTracker. Observations are spaced five seconds apart, with explicit stop observations. Three events qualify; one short event is excluded from daily summaries.

On 20 November, the fixture contains 60 seconds at interface Focus 20 and 120 seconds at Focus 80. Their duration-weighted Focus is 60, rather than the unweighted average of 50. Another 30-second event belongs to 21 November.

~~~text
Qualified events (>=30 observed seconds): 3
Qualified observed seconds: 210.00
2026-11-21 | seconds=30.00 | tracks=1 | albums=1 | interface-focus=50.00
2026-11-20 | seconds=180.00 | tracks=2 | albums=1 | interface-focus=60.00
~~~

The full stdout is in [expected-output.txt](expected-output.txt). Random event UUIDs are deliberately absent from the report.

## Source boundaries

| File | Origin |
| --- | --- |
| MemoryModels.swift | Unmodified selected declarations from the app's model file |
| ListeningSessionTracker.swift | Complete production file, copied byte-for-byte |
| MemoryBuilders.swift | Unmodified ListeningDay declaration and four selected production functions |
| Demo.swift and executable entry point | New showcase-only decoding, invocation and reporting wrapper |
| Synthetic observations and tests | New examples for this repository |

The four builder functions are listeningDays, longestPlayedAlbumArtworkURL, qualified and weightedFocus. No production code outside this allowlist is included. See [source provenance](../../docs/SOURCE_PROVENANCE.md).

The wrapper starts a fresh tracker for each named fixture session. It is not the app's production observation transport, persistence layer or archive decoder. Tests send additional observation sequences directly into the tracker to exercise pause, seek, gap and transition behavior.

## Interpretation

The output is descriptive. The qualification threshold is a product convention and interface Focus is a presentation setting, not inferred attention. The daily date comes from session start in the supplied source timezone; the package does not reassign elapsed seconds across midnight.

Read [methodology and limitations](../../docs/LISTENING_DATA.md) before interpreting the summaries. No open-source licence is granted; see [rights](../../RIGHTS.md).
