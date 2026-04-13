# Project Overview

This document provides a high-level overview of the SwiftShare project. SwiftShare is a sophisticated cross-platform multimedia streaming and collaboration application. It enables real-time peer-to-peer (P2P) communication, adaptive media streaming, and robust user interaction features.

## Components

The project consists of three main components:

1.  **Frontend**: A Flutter application providing a seamless and highly interactive user UI, capable of operating on mobile and web platforms.
2.  **Backend**: A robust .NET Core application providing secure authentication, media management, signaling, load balancing, and admin control services.
3.  **Scripts/Utilities**: Python scripts incorporating AI tools (like OpenAI's Whisper) for automatic audio transcription and subtitle generation.

## Key Features

- **P2P Video & Media Streaming**: Uses WebRTC, DataChannels, and a custom Chunk Manager to distribute streaming load among peers and reduce server load.
- **HLS Adaptive Streaming**: Supports multiple resolutions (360p, 480p, 720p, 1080p) to dynamically scale with network conditions.
- **Network Mobility Management**: Ensures seamless transitions between WiFi and Mobile Data, saving stream states and automatically resuming connections.
- **Shorts Feed**: A TikTok-style vertical video feed for high engagement.
- **Real-Time Collaboration**: Live chat, emojis, and real-time file sharing.
- **Subtitles & Multi-Audio Tracks**: Auto-generation of multi-language subtitles via AI models.
- **Admin Control Panel**: Comprehensive dashboards for managing users, monitoring network metrics, and controlling platform content.
- **Authentication & Security**: Secure JWT-based access control and role-based permissions.
