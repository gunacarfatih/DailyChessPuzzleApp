<div align="center">

<img src="frontend/assets/branding/app_icon.png" alt="Checkrix app icon" width="128">

# Checkrix

**Think. Solve. Master.**

A full-stack chess tactics platform for daily challenges, competitive puzzle solving, personalized training, and real-time social play.

[![Backend CI](https://github.com/gunacarfatih/DailyChessPuzzleApp/actions/workflows/backend-ci.yml/badge.svg?branch=main)](https://github.com/gunacarfatih/DailyChessPuzzleApp/actions/workflows/backend-ci.yml)
[![Web CI](https://github.com/gunacarfatih/DailyChessPuzzleApp/actions/workflows/web-ci.yml/badge.svg?branch=main)](https://github.com/gunacarfatih/DailyChessPuzzleApp/actions/workflows/web-ci.yml)

![.NET](https://img.shields.io/badge/.NET-10-512BD4?style=flat-square&logo=dotnet&logoColor=white)
![Flutter](https://img.shields.io/badge/Flutter-Dart-02569B?style=flat-square&logo=flutter&logoColor=white)
![Angular](https://img.shields.io/badge/Angular-22-DD0031?style=flat-square&logo=angular&logoColor=white)
![PostgreSQL](https://img.shields.io/badge/PostgreSQL-17-4169E1?style=flat-square&logo=postgresql&logoColor=white)
![Redis](https://img.shields.io/badge/Redis-7-DC382D?style=flat-square&logo=redis&logoColor=white)
![Docker](https://img.shields.io/badge/Docker-2496ED?style=flat-square&logo=docker&logoColor=white)

[**Open Checkrix ↗**](https://dailychesspuzzle.duckdns.org/) · [Features](#features) · [Architecture](#architecture) · [Getting started](#getting-started) · [Testing](#testing)

</div>

---

## About

Checkrix brings together chess tactics, progressive learning, and multiplayer competition in a single platform. The project combines a Flutter client, an Angular web application, and a shared ASP.NET Core API.

The goal is not only to offer an engaging chess experience, but also to demonstrate practical software engineering: secure authentication, concurrent game sessions, distributed caching, real-time communication, database integrity, automated testing and CI/CD.

## Features

| Game mode | Description |
| :--- | :--- |
| 🧩 **Daily Puzzle** | Solve the daily tactical challenge and compete on score-based leaderboards. |
| 🎁 **Bonus Puzzle** | Unlock an additional timed puzzle after a qualifying daily performance. |
| ⚡ **Puzzle Rush** | Race against the clock, solve increasingly challenging puzzles, and aim for a personal best. |
| 🎯 **Puzzle Practice** | Improve specific tactical skills with rating and theme-based puzzle selection. |
| 📴 **Offline Practice** | Practice using downloadable puzzle packs and locally stored attempts in the Flutter client. |
| ⚔️ **Puzzle Battle** | Challenge other players in real-time puzzle matches, with competitive ratings and match history. |

### Beyond the board

- **Leaderboards** — daily, weekly, monthly and all-time rankings, with country and friends-based views.
- **Player progression** — profile statistics, experience points, ranks, achievements and streaks.
- **Social experience** — friend requests, player search, privacy controls, blocking and reporting.
- **Real-time messaging** — conversations, message requests, typing indicators and read receipts.
- **Accounts** — email verification, Google authentication, password management and account deletion.
- **Localization** — Turkish, English, German, French and Spanish.
- **Personalization** — light and dark themes and a responsive interface.

## Architecture

```mermaid
flowchart TB
    F["Flutter · Mobile / Desktop clients"]
    W["Angular · Web client"]
    P["Caddy · HTTPS reverse proxy"]
    N["Web container · Angular / Nginx"]
    A["ASP.NET Core 10 · REST API / SignalR"]
    G["Game sessions / Scoring / Authentication"]
    D[("PostgreSQL · Persistent data")]
    R[("Redis · Sessions / Cache / SignalR backplane")]

    F --> P
    W --> P
    P --> N
    P --> A
    A --> G
    G --> D
    G --> R
```

The backend owns game rules and score calculation. Clients render the board, submit operations, and present the server's authoritative session state. SignalR delivers live updates across supported game and social features.

PostgreSQL stores durable application data, while Redis supports game sessions, caching and real-time infrastructure.

### Engineering highlights

- Server-side move validation, score calculation and session timing.
- Operation IDs and idempotent handling of retried game requests.
- Redis-backed session state, recovery workflows and optimistic concurrency controls.
- Transactional persistence, database constraints and EF Core migrations.
- Outbox-based leaderboard updates and cache invalidation.
- JWT authentication, refresh token rotation and token family management.
- HttpOnly refresh cookies for the web client and secure token storage for Flutter.
- Rate limiting, email verification, account deletion safeguards and structured logging.
- Application health checks, Redis integration tests and automated build pipelines.

## Technology stack

| Layer | Technologies |
| :--- | :--- |
| API | C#, ASP.NET Core 10, Entity Framework Core 10, REST, SignalR |
| Mobile & desktop | Flutter, Dart, Provider, Dio, flutter_secure_storage, SQLite |
| Web | Angular 22, TypeScript, RxJS, Transloco, chess.js, cm-chessboard |
| Data | PostgreSQL 17, Redis 7, Npgsql, StackExchange.Redis |
| Infrastructure | Docker, Caddy, Nginx, GitHub Actions |
| Observability | Serilog, health checks |
| Testing | xUnit, ASP.NET Core integration tests, Flutter Test, Vitest |

## Repository structure

```text
DailyChessPuzzleApp/
├── backend/
│   ├── DailyChessPuzzleApi/          # REST API, game rules and services
│   ├── DailyChessPuzzleApi.Tests/    # Backend automated tests
│   ├── DailyChessPuzzle.DataImporter/ # Chess puzzle dataset importer
│   ├── DailyChessPuzzle.SignalRTester/
│   ├── ReusableCaching/
│   └── Dockerfile
├── frontend/                        # Flutter application
│   ├── lib/
│   ├── test/
│   ├── assets/
│   └── pubspec.yaml
├── web/                             # Angular application
│   ├── src/
│   ├── public/
│   └── Dockerfile
└── .github/workflows/               # Backend and web CI/CD
```

## Getting started

### Prerequisites

- .NET 10 SDK
- Flutter SDK compatible with the Dart SDK declared in [pubspec.yaml](frontend/pubspec.yaml)
- Node.js compatible with Angular 22 and npm
- PostgreSQL 17 and Redis 7 (local installations or Docker containers)
- Git

Clone the repository:

```bash
git clone https://github.com/gunacarfatih/DailyChessPuzzleApp.git
cd DailyChessPuzzleApp
```

### 1. Backend

Prepare a local PostgreSQL database and Redis instance. The backend's development configuration requires connection strings and secrets. Use .NET user secrets or environment variables rather than committing credentials.

| Configuration key | Purpose |
| :--- | :--- |
| `ConnectionStrings:DefaultConnection` | PostgreSQL connection string |
| `ConnectionStrings:Redis` | Redis connection string |
| `JwtSettings:Secret` | Strong signing secret |
| `OtpSettings:Secret` | Separate Base64-encoded 32-byte secret |
| `PublicIdSettings:Secret` | Independent public identifier secret |
| `GoogleAuth:WebClientId` | Google OAuth web client ID, if using Google login |

Email delivery and external authentication require their corresponding service configuration. Feature-specific settings are maintained in the backend configuration files.

From the repository root:

```bash
dotnet tool restore
dotnet restore backend/DailyChessPuzzle.slnx
dotnet ef database update --project backend/DailyChessPuzzleApi --startup-project backend/DailyChessPuzzleApi
dotnet run --project backend/DailyChessPuzzleApi --launch-profile http
```

The local HTTP API listens on port `5053`. Development Swagger UI and health endpoints are available at:

- `http://localhost:5053/swagger`
- `http://localhost:5053/health/ready`

A new database also needs a puzzle dataset before game modes can be exercised. See the [dataset importer](backend/DailyChessPuzzle.DataImporter/Program.cs) for its supported arguments and configuration.

### 2. Flutter

Open a second terminal from the repository root:

```bash
cd frontend
flutter pub get
flutter run --dart-define=API_BASE_URL=http://10.0.2.2:5053
```

The example uses an Android emulator. On a physical device, use the development computer's LAN address and ensure the device can reach the API. For release builds, configure an HTTPS API URL.

The Flutter project includes source targets for multiple platforms; iOS release signing and Apple authentication are not yet configured.

### 3. Angular

From the repository root:

```bash
cd web
npm ci
npm start
```

Open `http://localhost:4200`.

The checked-in development proxy targets the configured deployed backend. To work with a local API, change the targets in [proxy.conf.json](web/proxy.conf.json) to `http://localhost:5053`, set `secure` to `false` and retain WebSocket support for the hub route. Restart the development server after changing the proxy.

## Testing

Run these commands from the repository root:

| Component | Command |
| :--- | :--- |
| Backend | `dotnet test backend/DailyChessPuzzleApi.Tests` |
| Flutter | `cd frontend && flutter test` |
| Angular | `cd web && npm test -- --watch=false` |

Backend integration tests use PostgreSQL and Redis where required. See the [Backend CI workflow](.github/workflows/backend-ci.yml) for service containers, test environment variables and pipeline details.

Static validation and builds:

```bash
dotnet build backend/DailyChessPuzzle.slnx
```

```bash
cd frontend
flutter analyze
```

```bash
cd web
npm run build
```

## CI/CD & deployment

The repository maintains separate [backend](.github/workflows/backend-ci.yml) and [web](.github/workflows/web-ci.yml) CI pipelines. Their associated CD workflows build and deploy containerized services after successful qualifying runs on the main branch.

Docker images, HTTPS reverse proxying, health checks and automated migration handling form the deployment infrastructure.

## Project status

Checkrix is an actively developed internship and software engineering project.

- Android and web clients are implemented.
- iOS signing and Sign in with Apple remain future release tasks.
- Store-ready privacy documentation, moderation tooling and further deployment safeguards are planned.

The platform is under ongoing development; implementation status should not be interpreted as app-store approval or independent security certification.

---

<div align="center">

**Developed by [Fatih Günaçar](https://github.com/gunacarfatih)**

Chess tactics · Full-stack engineering · Real-time systems

</div>
