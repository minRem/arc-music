# Selected engineering decisions

These decisions describe the current Native implementation and its documented contracts. This showcase does not reproduce the full app or independently certify every contract.

## Preserve a meaningful playback identity

A song may appear more than once in a queue. Playback therefore tracks occurrences, not only song IDs. Serialized commands and revision/identity checks prevent a late asynchronous result from replacing newer playback intent.

Scrubbing updates a local visual position during dragging and submits a final seek on release. Native player access stays on MainActor so time sampling and seeking do not race through independent owners.

## Treat the listening record as observed evidence

The session tracker separates elapsed observed time from song position. Long observation gaps do not become invented listening time, pauses do not accumulate time, and checkpoints retain the same session identity.

The public package makes these behaviors inspectable with synthetic observations. It does not exercise MusicKit's delivery timing or real audio playback.

## Protect existing local data

MemoryRepository serializes writes and treats the snapshot as the commit point. Corrupt, unreadable, unsupported or wrong-profile stores are protected instead of being silently replaced with empty data. Import validates relationships, assets and existing identities before committing; a durable journal supports interruption recovery.

Deleting a record creates a tombstone. Later archive imports or sync merges must not resurrect a deleted entity. Audio cleanup is conditional on references, tombstones and pending work, rather than a blanket cleanup of the recordings directory.

## Keep cloud transfer optional and bounded

Memory sync uses the user's private CloudKit database. Edits are coalesced, listening uploads are paced, and quota or thermal conditions can pause uploads. Audio sync has a separate inclusion choice.

Local development work additionally addresses stale upload bookkeeping when switching CloudKit environments and the ability to stop an initial upload. These changes are not presented as independently verified production-release behavior in this repository.

## Bound work around artwork and interface updates

Artwork is cached on disk and decoded through bounded caches near use. Large collections should not require retaining every cover as a full decoded image. Playback-clock changes are filtered away from large collection views.

Album-derived atmosphere and its motion have explicit visual contracts. Optimizations must preserve the accepted appearance rather than silently substituting another effect. A successful build is not a frame-rate or thermal measurement.

## Keep demonstration and production data apart

The dedicated Demo target uses original synthetic catalog and Memory data, isolated storage and silent simulated playback. Ordinary app startup does not seed demonstration content. Public screenshots come from this approved capture material.

Release resources must exclude runtime Memory, checkpoints, import journals, voice recordings and development diagnostics. App and widget resource guards are part of the private project's release process.
