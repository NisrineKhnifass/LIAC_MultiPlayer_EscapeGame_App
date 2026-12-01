# LIAC – Real-Time Multi-Team Allocation & Escape Game Engine

![Status](https://shields.io)
![Version](https://img.shields.io/badge/version-1.0-blue)
![License](https://shields.io)

## Overview

**LIAC (Lost In A Club)** is a real-time, multi-team interactive game platform engineered for sports arenas and stadiums (developed in partnership with **H3P Solutions**). Participants compete in physical spaces by scanning QR codes to unlock location-based puzzles, while a centralized backend orchestrates **collision-free dynamic zone allocation**, **FIFO queuing**, and **live leaderboard synchronization**.

The system comprises two cross-platform web interfaces backed by a stateful REST engine:
* **Player Client (Flutter Web)**: Mobile-first interface for team creation, QR scanning, puzzle resolution, and live race tracking.
* **Admin Control Plane (Flutter Web & Node.js/Express)**: Real-time session orchestrator, dynamic difficulty switcher, PDF QR code generator, and live telemetry dashboard.

---

## Core Engineering & Concurrency Architecture

To guarantee zero physical collisions between competing teams in real time, the backend enforces strict concurrency and capacity invariants:

* **Atomic Zone Locking**: All state mutations pass through a backend software lock (`writeState`), recalculating active zone occupancy atomically from live team states to eliminate race conditions and desynchronization.
* **Capacity & Contention Formula**: To prevent deadlocks and maintain fluid team rotation, the engine enforces a strict upper bound on concurrent teams relative to total available zones (Z), ensuring **30% to 40% free capacity** at any given time:
  \[N_{\text{max teams}} = \left\lfloor \frac{2 \times Z}{3} \right\rfloor\]
* **Automated FIFO Queuing**: When all playable zones are occupied, incoming teams are placed in a First-In-First-Out queue with automatic timer suspension until a zone is released.
* **Deterministic State Persistence**: Single-source-of-truth JSON state store (`state.json`) paired with client-side `SharedPreferences` for seamless session recovery upon page reload.

---

## Key Features

### Admin Control Plane
* **Dynamic Content Management**: CRUD interface for multi-format puzzles (text, image, text + image) with cloud media hosting via **Cloudinary** and SHA-256 authenticated access.
* **Instant Difficulty Switching**: Hot-swaps active question sets across all connected player clients in real time.
* **Automated QR Code & PDF Pipeline**: Generates and exports print-ready individual or batched PDF sheets mapped to physical zone IDs.
* **Live Telemetry Dashboard**: Tracks active teams, real-time zone occupancy, timeouts, and completion metrics.

### Player Client
* **Low-Friction Onboarding**: 4-digit PIN team creation and lobby synchronization.
* **Real-Time Clock & Penalty Engine**: Synchronized team timers featuring automatic pause states during FIFO waits, configurable zone timeouts, and **+10s time penalties** for incorrect submissions.
* **Live Color-Coded Leaderboard**: Real-time ranking displaying team progress across completed (green), active (orange), and occupied (red) zones.

---

## Project Structure

```text
liac/
├── app/                        # Player Client (Flutter Web / Dart)
│   ├── lib/
│   │   ├── pages/              # Lobby, QR Scanner, Puzzle, Queue & Leaderboard views
│   │   ├── services/           # State polling, team PIN persistence & timer sync
│   │   ├── models/             # Data schemas
│   │   └── widgets/            # Real-time timer overlays
│   └── pubspec.yaml
│
└── site_web/
    ├── backend/                # Stateful REST API (Node.js / Express)
    │   ├── server.js
    │   ├── routes/             # Atomic zone locks, FIFO queue, session & CRUD endpoints
    │   └── data/               # Centralized state.json & questions.json
    │
    └── frontend/               # Admin Control Plane (Flutter Web / Dart)
        ├── lib/
        │   ├── pages/          # SHA-256 Auth, Session Config, PDF QR Exporter & Dashboard
        │   └── services/       # API clients & Cloudinary integration
        └── pubspec.yaml
```

---

## Local Setup & Execution

### Prerequisites
* [Node.js](https://nodejs.org/) v18+
* [Flutter](https://flutter.dev/) 3.x (with `web` target enabled)

### 1. Clone the Repository
```bash
git clone https://github.com
cd liac
```

### 2. Start the Backend API
```bash
cd site_web/backend
npm install
npm start
# REST API running on http://localhost:3000
```

### 3. Launch the Admin Control Plane
```bash
cd site_web/frontend
flutter pub get
flutter run -d chrome
```
*Navigate to **Game Management → Start New Session** to initialize physical zones and team capacity.*

### 4. Launch the Player Client
```bash
cd app
flutter pub get
flutter run -d chrome
```
*(Note: All three services must run concurrently for full end-to-end simulation).*

---

## Future Roadmap
* **Interactive Venue Mapping**: Real-time spatial visualization of team positions over stadium blueprints.
* **Event-Driven CRM Hooks**: Post-puzzle micro-surveys with time-bonus incentives.
* **Automated Load & Concurrency Testing**: Stress-testing suite simulating high-concurrency team transitions.

---

## Team & License

Developed as a 4-engineer software engineering project at **ENSICAEN** (2025–2026) for **H3P Solutions**:
* **Nisrine Khnifass** — *Project Lead & Full-Stack Developer*
* **Adnane Bourzigui** — *System Architect & Backend Developer*
* **Houda Rhrarouch** — *Flutter Web & UI/UX Developer*
* **Anas Kartaoui** — *DevOps, GitLab CI/CD & Integration*

Licensed under the [MIT License](./LICENCE) — Copyright (c) 2026 ENSICAEN.
