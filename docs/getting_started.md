# Getting Started

This guide will help you to set up and run the SwiftShare project.

## Prerequisites

- [.NET 8.0+ SDK](https://dotnet.microsoft.com/download)
- [Flutter SDK](https://flutter.dev/docs/get-started/install) (Ensure mobile/web targets are set up)
- [Python 3.8+](https://www.python.org/downloads/) (For AI Subtitles/Transcription)
- [Node.js](https://nodejs.org/) (Optional, for tooling)
- [FFmpeg](https://ffmpeg.org/download.html) (Ensure it's added to your system PATH)

## Backend Setup

The backend utilizes Clean Architecture and contains various domains like application logic, core properties, and infrastructural repos.

1.  Navigate to the `backend` directory where `SwiftShare.sln` is located.
2.  Run `dotnet restore` to install all C# project dependencies.
3.  Ensure database connections inside `Presentation.API/appsettings.json` are appropriately set up for your local SQL Server or SQLite.
4.  Run `dotnet ef database update` inside the `Presentation.API` folder to run migrations.
5.  Start the backend by running `dotnet run --project Presentation.API` or by using your IDE's Run configuration.

## Frontend Setup

The frontend is a Flutter-based client targeting mostly Android, iOS, and Web.

1.  Navigate to the `frontend` directory.
2.  Run `flutter pub get` to download required Dart packages (Provider, WebRTC, etc.).
3.  Connect an emulator or a physical device.
4.  Run `flutter run` to launch the application.

*Note for P2P Testing:* Use the root scripts like `TEST_P2P_LOGS.bat` or refer to `P2P_TESTING_GUIDE.md` when evaluating peer connections with multiple devices.

## Subtitle Scripts Setup

1.  Navigate to the `backend/Scripts` directory.
2.  Run `pip install whisper torch` (or `pip install -r requirements.txt` if available).
3.  Test installation by running `python test_whisper_installation.py`.
