# Vinandi

<p align="center">
  <img src="assets/Vinanadi_logo.jpeg" alt="Vinandi Logo" width="120" />
</p>

A modern, glassmorphic Flutter music player for streaming YouTube Music and playing local audio files, featuring background playback, offline downloads, personalized recommendations, and an Android hardware equalizer.

---

## Features

- **Home & Discovery**:
  - **Quick Picks Carousel**: Swipeable hero carousel of your top picks.
  - **Speed Dial Grid**: 3-row quick-access grid with a **Random Play** action.
  - **Dynamic YouTube Music Feed**: Browse latest releases, popular albums, trending songs, and dynamic YouTube Music home sections.
  - **Personalized Sections**: *Keep Listening*, *Forgotten Favorites*, and *Similar Recommendations* generated from local playback history.
- **Smart Search**:
  - Live autocomplete suggestions combining YouTube Music suggestions and persistent local search history (`flutter_typeahead`).
- **Audio Playback & Controls**:
  - Background playback and media notification controls powered by `just_audio` and `audio_service`.
  - Mini player and full-screen Now Playing view with queue/playlist support.
  - Configurable streaming audio quality and high-resolution album artwork loading.
- **Equalizer & Loudness Enhancer (Android)**:
  - Hardware-accelerated `AndroidEqualizer` and `AndroidLoudnessEnhancer`.
  - 10 built-in presets (**Regular**, **Classical**, **Dance**, **Flat**, **Folk**, **Heavy Metal**, **Hip-Hop**, **Jazz**, **Pop**, **Rock**) plus **Custom** band adjustments.
  - Persistent equalizer settings stored locally with Hive.
- **Library & Offline Support**:
  - Import and play local audio files (`file_picker`).
  - Create and manage custom playlists, favorites, and listening history.
  - Download tracks for offline playback.
- **Glassmorphic UI**:
  - Dark and light themes with animated mesh gradient backgrounds and frosted glass containers.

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
   git clone https://github.com/<your-username>/vinandi.git
   cd vinandi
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
- **Release Signing**: Before publishing Android release builds, configure your own `applicationId` and release signing config in `android/app/build.gradle.kts` (and keep `key.properties` / `.keystore` / `.jks` files untracked).

---

## License

This project is licensed under the MIT License. See the [LICENSE](LICENSE) file for details.
