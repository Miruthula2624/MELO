# MELO Mobile Application

The primary mobile client for **MELO**, a mobile-first, local-first personal music application built with Flutter and Dart for Android and iOS.

## Architecture

MELO Mobile operates as an autonomous, self-contained music application. It plays locally stored audio files directly using native device codecs without requiring network connections or the optional Python backend.

- **Frontend Framework**: Flutter / Dart
- **Target Platforms**: Android & iOS
- **Local Persistence Layer (Upcoming)**: Drift / SQLite (On-device)
- **Local Media Engine (Upcoming)**: `just_audio` & `audio_service`

## Getting Started

### Prerequisites

- Flutter SDK (3.x or higher)
- Android Studio / Xcode (for Android and iOS build toolchains)

### Running the Application

```bash
# Fetch Flutter dependencies
flutter pub get

# Run on connected device or simulator
flutter run
```

### Running Tests

```bash
flutter test
```
