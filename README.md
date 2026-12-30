# SplitFlow — Shared Expense & Balance Tracker

A full-stack Splitwise-style shared expense tracker built with **FastAPI + SQLite**, a **PWA-enabled Web UI**, and a **Flutter (`flutter_bloc` / `Cubit`)** client.

## Features
- **Authentication:** Email/password signup and login with `bcrypt` hashing and `HS256` JWT tokens.
- **Groups & Members:** Create groups and add members (requiring both username and email).
- **Expenses:** Record who paid and split **equally** among selected participants or with **custom amounts**.
- **Balances & Debt Simplification:** Real-time net balances and greedy debt simplification to minimize transfers.
- **Settlements & History:** Record settlements, delete entries, filter/search transaction history, copy WhatsApp/Telegram summaries, and celebrate settling up.
- **UI & PWA:** Animated aurora + constellation background, cursor spotlight cards, SVG spending-share donut chart, scroll animations, and an **Install App** PWA button.

## Tech Stack
- **Backend:** FastAPI, SQLAlchemy, SQLite, PyJWT, bcrypt, Uvicorn
- **Web UI:** Vanilla HTML/CSS/JS + Canvas + SVG + PWA (`manifest.json`, `sw.js`)
- **Mobile (`splitflow/`):** Flutter + `flutter_bloc` (`Cubit`) + `equatable` + `http` + `shared_preferences`

## Run Locally
```powershell
cd backend
python -m venv .venv
.\.venv\Scripts\python.exe -m pip install -r requirements.txt
.\.venv\Scripts\python.exe -m uvicorn app.main:app --host 127.0.0.1 --port 8888 --reload
```
Open **http://localhost:8888** (and **http://localhost:8888/docs** for Swagger UI).

## Run Backend Tests
```powershell
cd backend
.\.venv\Scripts\python.exe -m tests.test_api
```

## Deploy on Render
Includes `render.yaml` (`rootDir: backend`, `buildCommand: pip install -r requirements.txt`, `startCommand: uvicorn app.main:app --host 0.0.0.0 --port $PORT`).
