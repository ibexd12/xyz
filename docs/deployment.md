# Deployment

This document describes how to deploy the SwiftShare application.

## Backend Deployment

The .NET backend can be deployed to various platforms like Azure, AWS, or a dedicated server.

### Docker

1.  Create a `Dockerfile` for the `Presentation.API` project.
2.  Build the Docker image.
3.  Run the Docker container.

## Frontend Deployment

The Flutter application can be built for Android, iOS, and web.

### Android

Run `flutter build apk` or `flutter build appbundle` to create the Android package.

### iOS

Run `flutter build ios` to create the iOS application.

### Web

Run `flutter build web` to create the web application.
