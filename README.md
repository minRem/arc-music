# ARC Music

**Music, remembered.**

A native Apple Music player for **Mac, iPhone and iPad**, independently developed by **Daniel Chen**. ARC gives albums room to breathe and connects everyday listening with the Moments you choose to keep.

[Website](https://arcmusic.app) · [App Store](https://apps.apple.com/app/id6810639170) · [Support](https://arcmusic.app/support) · [Privacy](https://arcmusic.app/privacy)

![ARC Music's Vinyl Now Playing style, using original demonstration artwork](assets/style-vinyl.webp)

This repository presents the released product, explains selected engineering decisions, and includes a runnable Swift example extracted from ARC's listening-data implementation. The full application source remains private.

## The experience

- **One library, three perspectives.** Browse an ordered Library, a cinematic Film view, or an immersive Wall of album artwork. Search Apple Music beyond your own library.
- **Make room for the song.** Ambient–Focus adjusts atmosphere and information density without changing playback. Choose Standard, Vinyl, Film, Print or Shelf; Ocean is also available on Mac.
- **Keep a Moment.** Save a point in a song with your own note, tags and, if you choose, a voice recording. Revisit Listening Days, Albums Revisited and Listening Rhythms.
- **Watch a Chapter.** Completed weeks, months and years become in-app films drawn from listening recorded by ARC and saved Moments.
- **Keep music nearby.** Use the floating Mac Mini Player or iPhone/iPad Home Screen widgets.
- **Keep control of your data.** Memory is stored locally. Optional iCloud sync uses your own private CloudKit database; voice audio needs a separate opt-in. Manual export/import remains available.

<table>
<tr>
<td width="50%"><img src="assets/library.webp" alt="ARC Library with original demonstration albums"><p><strong>Library</strong> — a continuous album collection.</p></td>
<td width="50%"><img src="assets/wall.webp" alt="ARC Wall with original demonstration albums"><p><strong>Wall</strong> — artwork as a browsing surface.</p></td>
</tr>
<tr>
<td><img src="assets/moment.webp" alt="A saved ARC Moment with a synthetic note"><p><strong>Moments</strong> — a song, a saved second, your words.</p></td>
<td><img src="assets/chapter-v3-opening.webp" alt="A Chapters film opening with sample listening records"><p><strong>Chapters</strong> — listening brought back into a story.</p></td>
</tr>
</table>

These are actual Native interfaces using demonstration content. They illustrate selected versions and layouts; see [the gallery and image provenance](docs/PRODUCT.md#screenshots).

## Engineering overview

ARC is implemented in Swift and SwiftUI, with MusicKit for Apple Music access and playback, Foundation-based listening-data processing, and CloudKit for optional private Memory sync. The app supports eight interface languages.

The engineering work includes serialized playback commands, recording identity, bounded artwork caching, durable local persistence, conflict-aware archive import, and platform-specific interaction. See [architecture](docs/ARCHITECTURE.md) and [engineering decisions](docs/ENGINEERING.md).

## Explore the listening-data example

The self-contained [Swift package](examples/listening-data/README.md) includes the production listening-session tracker, selected production model definitions and daily aggregation functions. Synthetic playback observations exercise the same tracker without Apple Music access, credentials, audio, or network requests.

~~~sh
cd examples/listening-data
swift test
swift run arc-listening-demo
~~~

**Requires Swift 6.2 or later; macOS 15+ or a supported Linux Swift toolchain.** No external package dependencies.

The example illustrates observed-time accounting, pause and observation-gap handling, qualification thresholds, local-date grouping and duration-weighted summaries. [Methodology and limitations](docs/LISTENING_DATA.md) distinguish these descriptive rules from statistical inference.

## Project ownership and scope

Daniel Chen is ARC Music's independent developer. The project brings together product direction, interface design, implementation, testing and release work. [Contributions and AI assistance](docs/CONTRIBUTIONS.md) explain the scope of this showcase and how it was prepared.

This is a product and engineering case study. It does not claim that ARC performs validated preference inference, emotion detection, or machine-learning recommendation.

The app is available through the App Store; see the listing for current availability and compatibility. Repository checks concern the extracted example, not full-app device validation. See [verification and current boundaries](docs/VERIFICATION.md).

## Repository guide

| Resource | Contents |
| --- | --- |
| [Product](docs/PRODUCT.md) | Features, platform differences and screenshot gallery |
| [Architecture](docs/ARCHITECTURE.md) | Playback, local storage and optional sync boundaries |
| [Listening data](docs/LISTENING_DATA.md) | Measurement choices, summaries and limitations |
| [Engineering](docs/ENGINEERING.md) | Selected reliability and performance decisions |
| [Swift example](examples/listening-data/README.md) | Runnable demonstration, fixtures and tests |
| [Verification](docs/VERIFICATION.md) | What was checked and what remains outside the evidence |
| [Source provenance](docs/SOURCE_PROVENANCE.md) | Exact extraction scope and source fingerprints |

**Rights:** public visibility does not grant an open-source licence. Application code, selected extracts, documentation, artwork and branding remain subject to [reserved rights](RIGHTS.md).

For product questions: [support@arcmusic.app](mailto:support@arcmusic.app).
