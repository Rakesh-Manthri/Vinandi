# Vinandi

<p align="center">
  <img src="assets/Vinanadi_logo.jpeg" alt="Vinandi Logo" width="120" />
</p>

A modern, glassmorphic Flutter music player for streaming YouTube Music and playing local audio files, featuring background playback, offline downloads, personalized recommendations, and an Android hardware equalizer.

---

## App preview

<img src="docs/library.png" width="260" alt="Library with sample playlists"> <img src="docs/settings.png" width="260" alt="Playback settings">

[Watch the UI demo](docs/vinandi.mp4) · [Android releases](https://github.com/Rakesh-Manthri/Vinandi/releases)

Preview of the earlier 1.1 layout, captured with Flutter's test renderer and sample data. For Obtainium, select the GitHub repository and filter APKs by `Vinandi-universal.apk`.

## Features

- **Home & Discovery**:
  - **Quick Picks Carousel**: Swipeable hero carousel of your top picks.
  - **Speed Dial Grid**: 3-row quick-access grid with a **Random Play** action.
  - **Dynamic YouTube Music Feed**: Browse latest releases, popular albums, trending songs, and dynamic YouTube Music home sections.
  - **Personalized Sections**: *Keep Listening*, *Forgotten Favorites*, and *Similar Recommendations* generated from local playback history.
- **Smart Search**:
  - Search songs, artists, albums and playlists with autocomplete and recent searches. Use Offline for downloads, imports and saved local tracks.
  - Open a track or search in JioSaavn through its app or website. Streaming stays in JioSaavn.
- **Audio Playback & Controls**:
  - Background playback and media notification controls powered by `just_audio` and `audio_service`.
  - Mini player and full-screen Now Playing view with queue/playlist support.
  - Shuffle, repeat, reorder upcoming tracks and save the queue as a playlist.
  - Lyrics, playback speed, sleep timer and optional crossfade for supported local files.
  - Configurable streaming quality, Android Auto, a home screen widget and single-track Cast handoff.
- **Equalizer & Loudness Enhancer (Android)**:
  - Hardware-accelerated `AndroidEqualizer` and `AndroidLoudnessEnhancer`.
  - 10 built-in presets (**Regular**, **Classical**, **Dance**, **Flat**, **Folk**, **Heavy Metal**, **Hip-Hop**, **Jazz**, **Pop**, **Rock**) plus **Custom** band adjustments.
  - Persistent equalizer settings stored locally with Hive.
- **Library & Offline Support**:
  - Import and play local audio files (`file_picker`).
  - Create and manage custom playlists, favorites, and listening history.
  - Automatically use downloaded copies in online playlists. Back up the library or export individual playlists.
  - Listening statistics and optional ListenBrainz submission.
- **Glassmorphic UI**:
  - Light and dark themes with tinted cards, compact navigation and an adaptive player. The gradient stays still by default. Optional motion follows your device's reduced motion preference.

---

## Tech Stack

- **Framework**: Flutter (Dart SDK `^3.11.1`)
- **Audio Engine**: `just_audio`, `just_audio_background`, `audio_service`, `rxdart`
- **YouTube Integration**: `youtube_explode_dart`, `yt_music`
- **Local Storage**: `hive`, `hive_flutter`, `path_provider`
- **Dependency Injection**: `get_it`
- **UI & Utilities**: `flutter_typeahead`, `file_picker`, `permission_handler`, `http`, `html`

---

## Project Structure

```text
lib/
├── core/
│   ├── constants/      # Static constants & sample tracks
│   ├── di/             # GetIt service locator setup
│   ├── models/         # Track & playback position models
│   ├── services/       # Audio handler, YouTube, playlists, downloads
│   ├── theme/          # Light/dark themes & neo-shadow tokens
│   └── widgets/        # GlassContainer, MeshBackground, context menus
└── features/
    ├── downloads/      # Offline downloads screen
    ├── history/        # Playback history screen
    ├── home/           # Home tab (Quick Picks, Speed Dial, feed)
    ├── navigation/     # Main navigation shell & mini player host
    ├── player/         # Now Playing screen & MiniPlayer widget
    ├── playlists/      # Playlists tab & playlist detail screen
    ├── search/         # Search tab with autocomplete & history
    └── settings/       # Settings tab & Equalizer screen
```

---

## Getting Started

### Prerequisites

- [Flutter SDK](https://docs.flutter.dev/get-started/install) (Dart `^3.11.1`)
- Android Studio / Xcode (for mobile builds)

### Installation

1. Clone the repository:
   ```bash
   git clone https://github.com/Rakesh-Manthri/Vinandi.git
   cd Vinandi
   ```

2. Install dependencies:
   ```bash
   flutter pub get
   ```

3. Run the app:
   ```bash
   flutter run
   ```

### Platform Notes

- **Equalizer & Loudness Enhancer**: Uses Android's native audio effects (`AndroidEqualizer` and `AndroidLoudnessEnhancer`). Non-Android platforms gracefully display an informational fallback in the Equalizer screen.

### Android release signing

For local testing, run `flutter build apk --release --split-per-abi`. With no signing settings, Gradle signs the APKs with the local debug key. These APKs are for testing only. Android requires the same signing key for in-place upgrades.

For production, supply the four environment variables below or create the ignored file `android/key.properties`. Environment variables take precedence. Gradle rejects incomplete settings and missing keystore files before packaging.

| Environment variable | Property in `android/key.properties` |
| --- | --- |
| `VINANDI_KEYSTORE` | `storeFile` (absolute path or relative to `android/app`) |
| `VINANDI_STORE_PASSWORD` | `storePassword` |
| `VINANDI_KEY_ALIAS` | `keyAlias` |
| `VINANDI_KEY_PASSWORD` | `keyPassword` |

### Publishing Android releases

On a trusted computer with Python 3, JDK 17 and GitHub CLI, sign in with `gh auth login` as a repository administrator. Run `python3 tool/setup_signing.py` to check a keystore, configure signing and start a release. Enter `NEW` only for a first release without an existing signing key. The helper saves new keys in `~/.vinandi/release.p12`. Back up the file and password before confirming publication. Never commit or paste them into chat.

For manual setup, set the repository Actions secrets `VINANDI_KEYSTORE_BASE64` (the entire keystore encoded as Base64), `VINANDI_STORE_PASSWORD`, `VINANDI_KEY_ALIAS` and `VINANDI_KEY_PASSWORD`. Keep the key backed up outside the repository.

- Increase both parts of `version` in pubspec.yaml, for example from `1.2.0+3` to `1.2.1+4`. Pushing the change to main runs the checks, signs and verifies four APKs and publishes a GitHub Release with a matching tag, generated notes and SHA-256 checksums.
- To publish an existing version, push its matching tag (e.g. `v1.2.0`), create or publish a GitHub Release with that tag (draft or published), or run **Actions → Android → Run workflow** on main with **Publish** selected. Existing releases with all four APKs and `SHA256SUMS` are preserved; releases missing any of those assets get freshly signed and verified files attached.
- Pull requests and manual runs with publishing off provide a seven-day test artifact. Those APKs use a temporary debug identity and cannot upgrade a production installation.

---

## License

This project is licensed under the MIT License. See the [LICENSE](LICENSE) file for details.
