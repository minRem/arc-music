# Architecture

The Native SwiftUI app is the implementation baseline. An earlier React prototype is a visual reference and is not included in this repository.

## Playback and observation

~~~mermaid
flowchart TD
    UI["SwiftUI views and controls"] --> Core["PlaybackCore: serialized commands"]
    Core --> Player["MusicKit ApplicationMusicPlayer"]
    Player --> Core
    Core --> Recorder["MemoryPlaybackRecorder"]
    Recorder --> Tracker["ListeningSessionTracker"]
    Tracker --> Repository["MemoryRepository actor"]
~~~

One profile-scoped service container owns playback, library access, catalog search, Memory recording and preferences. The Mac Mini Player and widget playback actions reuse that session rather than constructing independent queues or recorders.

Playback commands are serialized and queue occurrences have identities distinct from song titles or array positions. MusicKit player and playhead access share MainActor isolation. High-frequency progress updates are kept out of large Library and Memory view invalidation paths.

## Durable Memory and derived views

~~~mermaid
flowchart TD
    Repository["MemoryRepository actor"] --> Snapshot["Local Memory snapshot: schema v2"]
    Repository --> Voice["Local Voice manifest and audio"]
    Snapshot --> Derived["Derived Memory collections and Chapters"]
    Repository --> Archive["Explicit archive export and import"]
    Repository <--> Sync["Opt-in CloudKit sync"]
    Sync <--> Cloud["User's private iCloud database"]
~~~

The local Memory snapshot is the commit point for writes. A Voice-note manifest indexes separately stored audio. Import journals support recovery from interrupted multi-file imports; supported damaged stores can recover from a valid previous snapshot. Existing unreadable or unsupported files must not silently become empty writable data.

Derived collections are computed from records. Chapter film-look choices are separate local presentation data, not synced Memory. Voice recordings enter archives or cloud transfer only through the corresponding explicit inclusion choices.

## What each boundary contains

| Boundary | Data |
| --- | --- |
| Profile-local storage | Listening records, Moments, notes, tags, Voice manifest and recordings |
| Optional private CloudKit | Synced Memory records; voice audio only when included |
| Widget App Group | Bounded display snapshot, artwork and palette; no Memory or voice recordings |
| Apple Music | Authorized library, catalog, artwork and playback requests |
| This repository | Selected source extracts, synthetic fixtures, documentation and approved public imagery |

Preferences, queues, artwork caches and Chapter film looks are not Memory-sync payloads. There is no ARC-hosted account or analytics service.

The public Swift example stops at observation accounting and daily summaries. It does not implement the app's MusicKit, persistence, archive, widget or CloudKit integrations.
