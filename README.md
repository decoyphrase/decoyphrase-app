# DecoyPhrase App

A cross-platform, offline-first application for generating and managing ASCII-to-Decoy phrase mappings. This tool serves as a secure, local-only substitution cipher generator with a terminal-inspired user interface.

## Overview

DecoyPhrase Mobile enables users to create obfuscated text by mapping standard ASCII characters to specific "decoy" phrases. It is designed for scenarios requiring plausible deniability or manual text obfuscation without relying on external servers.

### Key Capabilities

- **Bidirectional Conversion**: Seamlessly convert between ASCII text and Decoy phrases.
- **Frequency-Based Mapping**: Intelligent slot allocation where frequently used characters (like 'e' or 'a') are assigned multiple decoy variants to increase entropy.
- **Offline Architecture**: Zero telemetry or external network calls. All data resides locally on the device.
- **Security**: Integrated application locking via Biometrics (Fingerprint/FaceID) and PIN.
- **Productivity**: Bulk editing tools and AI prompt generation to assist in creating large mapping datasets.

## Architecture

The application is built with **Flutter 3.10+** and employs a modular architecture to ensure separation of concerns between the UI, business logic, and data layers.

### Tech Stack

- **Language**: Dart 3.0+
- **Framework**: Flutter 3.10.4+
- **State Management**: GetX
- **Persistence**: SharedPreferences (User Prefs) & Flutter Secure Storage (Sensitive Data)
- **Authentication**: Local Auth (Biometrics)
- **Design System**: Custom "Terminal" theme based on JetBrains Mono typography.

### Module Structure

- **Core**: Shared resources, theme definitions (`app_theme.dart`), and reusable widgets (`terminal_text_field.dart`).
- **Data**: Data models (`MappingProject`, `MappingPair`) and service providers (`LocalStorageService`).
- **Modules**: Feature-specific logic containing Views and Controllers:
  - `Auth`: PIN and Biometric verification logic.
  - `MappingMaker`: Logic for generating frequency maps and editing slots.
  - `TextGenerator`: The core translation engine for ASCII <-> Decoy conversion.

## Security Model

1. **Local Storage**: Data is serialized to JSON and stored in the application's sandbox directory.
2. **Encryption**: Sensitive configuration flags and PIN hashes are stored using the device's secure enclave via `flutter_secure_storage`.
3. **Access Control**: Optional biometric gating prevents unauthorized local access to the application.

## Installation

### Prerequisites

- Flutter SDK 3.10.4 or higher
- Dart SDK 3.0 or higher
- Android Studio / Xcode (for mobile builds)
- Visual Studio (for Windows builds)

### Setup

1. Clone the repository:

   ```bash
   git clone https://github.com/decoyphrase/decoyphrase-app.git
   cd decoyphrase-app
   ```

2. Install dependencies:

   ```bash
   flutter pub get
   ```

3. Run the application:
   ```bash
   flutter run
   ```

## Usage Guide

### Creating a Project

1. Navigate to the Home screen and select "New Project".
2. Define the project name and the Seed Phrase (input text used to analyze character frequency).
3. The system will generate a "Draft Mapping" allocating slots based on character occurrence.

### AI-Assisted Generation

1. In the Mapping Maker, generate a Draft Mapping.
2. Open the "AI Prompt" panel to copy a structured prompt.
3. Use an LLM (like Gemini or ChatGPT) to generate the decoy words.
4. Paste the result into the "Bulk Editor" to populate your mapping instantly.

### file Handling

- **Export**: Projects are saved internally.
- **Import**: Drag and drop JSON mapping files into the "Text Generator" view (Desktop only) or use the file picker (Mobile).

## Platform Support

- **Android**: API Level 21+ (Tested)
- **iOS**: iOS 12+ (Tested)
- **Windows**: Windows 10+ (Tested)
- **macOS**: macOS 10.14+ (Tested)
- **Linux**: Supported but not extensively tested.
- **Web**: Supported with limitations (Drag & Drop features restricted).

## License

MIT License
