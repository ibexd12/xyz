# Backend

The `backend` directory houses the core .NET API for SwiftShare. It is structured using Clean Architecture to map complex business requirements into separate, maintainable layers.

## Core Responsibilities

1.  **Authentication & Security**: Handles JWT provisioning, token validation, and multi-tier role-based access.
2.  **WebRTC Signaling & P2P Routing**: Connects peers for direct data-channel and streaming transfers, lowering server strain.
3.  **Media Upload & Encoding**: Handles user video uploads and uses FFmpeg integrations to chunk out varying sets of HLS adaptational streams.
4.  **Admin Tools & Analytics**: Services that track platform health, bandwidth usage, and user reports.

## Projects

-   **Domain.Core (`Domain.Core.csproj`)**: Contains the core domain logic, central Entities, Enums, and Repository Interfaces. This has zero dependencies on infrastructure configurations.
-   **Application (`Application.csproj`)**: Houses Application Services, DTOs (Data Transfer Objects), MediatR commands/queries, and interfaces spanning core business logic elements such as user managers, or the Chunk Manager for P2P file shares.
-   **Infrastructure (`Infrastructure.csproj`)**: Responsible for connecting to databases (Entity Framework Core), file storage directories (`uploads/`, `subtitles/`), and interfacing with external environments or SignalR handlers.
-   **Presentation.API (`Presentation.API.csproj`)**: The ASP.NET Web API acting as the entry point. Hosts the controllers for REST endpoints, SignalR hubs for real-time WebSocket communication, and sets up dependency injection in `Program.cs`.

## Key Technologies

-   **C# 10 / .NET 8**
-   **ASP.NET Core Web API**
-   **SignalR** - For interactive real-time messaging, collaboration, and WebRTC initial signaling.
-   **Entity Framework Core** - ORM for relational data storage and queries.
-   **FFmpeg Wrapper / CLI** - For manipulating server-side video files.
