# Frontend

This directory contains the cross-platform Flutter frontend for the SwiftShare application. It aims to provide an interactive, fluid, and heavily scalable multimedia user experience.

## Core Responsibilities

1.  **P2P Video Streaming Client**: Incorporates `flutter_webrtc` to act as streaming peers, offloading CDN reliance dynamically. Uses a background Chunk Manager to store/serve files.
2.  **Shorts & Content Feed**: Employs infinite-scrolling logic and customized video caching interfaces to render TikTok-style vertical videos.
3.  **Adaptive Playback**: Automatically senses connection speeds (Bandwidth Monitor) and switches between 360p, 480p, 720p, and 1080p outputs seamlessly using `video_player`.
4.  **Network Mobility Management**: Can smartly resume disrupted P2P mesh sessions and HTTP streams if users switch abruptly from 4G/5G mobile networks to local WiFi.

## Structure

-   **`android/`**, **`ios/`**, **`linux/`**, **`macos/`**, **`web/`**, **`windows/`**: Platform-specific execution scripts, wrappers, and configuration (manifests, Info.plist, build.gradle, permissions).
-   **`lib/main.dart`**: The entry point, setting up providers, and bootstrapping app initialization.
-   **`lib/screens/`**: Holds UI logic, layout, and visual widgets for pages (e.g., Login, Admin Dashboard, Shorts Feed, File Transfer).
-   **`lib/features/`**: Centralizes domain-specific feature architectures (e.g., P2P module, Mobility module).
-   **`lib/core/`**: Shared theme definitions, constants, abstractions, and routing handlers.
-   **`lib/services/`**: Abstractions implementing network calls, HTTP handlers, WebRTC peer configurations, and socket streaming.

## Technologies Used

-   **Dart / Flutter**: Framework to compile single-codebase clients to native ARM or WebAssembly architectures.
-   **Provider / Riverpod**: For state management scoping application workflows globally.
-   **`flutter_webrtc`**: Direct peer connectivity API bridging.
-   **`video_player` / `audioplayers`**: Embedded engine for streaming custom HLS manifests securely.
-   **`connectivity_plus`**: Assesses network conditions for Mobility Management.
