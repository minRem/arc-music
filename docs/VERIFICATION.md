# Verification and boundaries

Prepared on 28 November 2026 from the Native workspace on the main branch. The source baseline commit and exact fingerprints are recorded in [source provenance](SOURCE_PROVENANCE.md). That commit is an extraction reference, not a released-version identifier.

## Repository checks

The accompanying [verification record](verification.json) records the local Swift toolchain, test result, demo-output check, source-extraction checks, image fingerprints and documentation-link checks performed during preparation.

The 18 XCTest cases passed locally after direct Swift compilation; the demo stdout matched the expected file exactly. Package.swift was separately compiled against PackageDescription 6.2 and its emitted manifest validated. The usual SwiftPM test launcher could not execute its nested sandbox in this environment, so a local swift test result is not claimed. The same source and test files were compiled directly, with an equivalent resource-bundle accessor supplied outside the repository. [The test log](test-results.txt) records the XCTest run.

The Swift example requires no Apple Music account, app entitlements or external package dependencies. A workflow repeats its tests and compares its demo output with the checked-in expected output after publication. Until GitHub runs it, local results are the only execution evidence; no hosted CI result is claimed.

The fixture records are synthetic and the example has no audio, recording, CloudKit, telemetry or network integration.

## Product status is separate

The app's current availability is described by the [official website](https://arcmusic.app/releases) and [App Store](https://apps.apple.com/app/id6810639170). The inspected project identifies the ordinary app as 1.2.0, build 6. The repository does not assume that a newer local fix has shipped.

Local documents describe follow-up iCloud work intended for 1.2.1: complete retransmission after stale Development/Production upload bookkeeping, missing-zone recovery, and stopping an initial upload. Physical-device verification and resource measurements are still recorded as pending.

Reopening the last playback session is paused work on a separate branch. Widget Clear/Tint adaptation remains unresolved and deferred. Automatic Moment resurfacing is disabled. These are not advertised as completed features.

No full Native build, device test, visual acceptance or performance benchmark was run to prepare this repository. Tests on the extracted module establish only the behaviors they exercise. No zero-loss persistence guarantee is made.

## Scope of the automated checks

The suite exercises synthetic observation streams and aggregate values, including the 30-second qualification boundary, pauses, observation gaps, seeking, track changes, long-pause splitting, historical date grouping and duration-weighted Focus. It also checks repeatable output for the supplied fixture.

It does not validate MusicKit availability, CloudKit transfer, archive crash recovery, screenshots on every supported device, accessibility throughout the app or production audio behavior.
