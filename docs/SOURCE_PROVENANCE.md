# Source provenance

The example was extracted on 28 November 2026 from the Native ARC implementation on the main branch, baseline commit **4c9909720409c1783ae415ef2346a6e59a971790**.

The extraction does not include the full application, private Git history or unrelated local changes. The included production files had no uncommitted changes when selected. The baseline commit is not evidence of an App Store release.

## Exact extraction

- **MemoryModels.swift:** MemoryProvider, MemoryTrack, ListeningMomentLink, ListeningOutcome, MemoryPresentation, ListeningFocusSummary, ListeningEvent, MemoryPlaybackObservation and the String normalization extension. Each declaration is included verbatim.
- **ListeningSessionTracker.swift:** the complete production file is copied byte-for-byte.
- **MemoryBuilders.swift:** ListeningDay and the functions longestPlayedAlbumArtworkURL, listeningDays, qualified and weightedFocus are included verbatim inside the original enum name. Unrelated models and builders are omitted.

Imports and the enclosing builder enum are retained or reconstructed to make the selected definitions standalone. Access levels, identifiers and algorithm bodies are unchanged. No reimplementation of the production tracker is substituted.

[Machine-readable fingerprints](source-provenance.json) record each source-file hash and corresponding included-file hash. The wrapper, fixture, manifest, tests, workflow and expected report are newly prepared showcase material.

## Image selection

[Image provenance](../assets/provenance.json) lists the exact website asset, description and SHA-256 for each copied image. Only approved public demonstration assets are included; broad asset directories and private presentation folders are not copied.

## Reproduction boundary

The package compiles selected Foundation-based logic outside the application's default MainActor isolation settings. It tests that logic in isolation and does not reproduce the SwiftUI/MusicKit runtime or the complete Native build configuration.
