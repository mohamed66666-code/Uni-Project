# University Services App

A university services application that brings essential student services into one place. The mobile application is built with **Flutter**, communicates with a **FastAPI REST API**, and stores operational data in **Microsoft SQL Server**.

The project is developed as an academic team project and includes student-facing services, role-aware university workflows, a relational database, and interactive API documentation.

---

## Table of Contents

- [Project Overview](#project-overview)
- [Key Features](#key-features)
- [System Architecture](#system-architecture)
- [Technology Stack](#technology-stack)
- [Project Team](#project-team)
- [Repository Structure](#repository-structure)
- [Database Overview](#database-overview)
- [Getting Started](#getting-started)
- [API Overview](#api-overview)
- [Implementation Status](#implementation-status)
- [Security and Current Limitations](#security-and-current-limitations)
- [Project Documentation](#project-documentation)

---

## Project Overview

University Services App is designed to make common university services easier to access through a single application. Instead of relying on separate channels for announcements, attendance, cafeteria orders, trips, and fee information, students can use one interface to access these services.

The current development setup uses a locally hosted SQL Server database. The Flutter client communicates with the backend through HTTP REST endpoints, while the backend handles validation, business rules, and database operations.

## Key Features

| Feature | Description | Current integration |
|---|---|---|
| User access | Sign in and retrieve the user's profile and role. The API also exposes registration and password-change endpoints. | Connected to API and database |
| Student profile and academic information | Retrieve student, department, faculty, course, and schedule information. | Connected for core profile and schedule data |
| Attendance | View attendance records and course statistics. | Connected to API and database |
| QR attendance sessions | Professors can create time-limited lecture sessions; students submit the session token to record attendance. | Connected to API and database; camera-based QR reading is not yet integrated |
| University announcements | Retrieve announcements, including university-wide or faculty-specific announcements. | Connected to API and database |
| Restaurant services | Browse restaurants and menus, create orders, and retrieve student orders. | Connected to API and database |
| University trips | Browse trips, book seats, view bookings, and cancel bookings. | Connected to API and database |
| Fees and payments | View fee balances and payment history, and record a payment transaction. | Connected to API and database; no external payment gateway is connected |
| Grades, library, exams, inquiries, and notifications | Additional application screens are included in the Flutter project. | Demonstration/local data; database integration is future work |

## System Architecture

```mermaid
flowchart TD
    A[Student / Professor / Administrator] --> B[Flutter Application]
    B -->|HTTP / JSON| C[FastAPI REST API]
    C -->|SQL queries| D[(Microsoft SQL Server)]
    C --> E[Validation and Business Rules]
    E --> D
```

### Main components

- **Frontend:** Flutter screens, navigation, application state, data models, and API client.
- **Backend:** FastAPI endpoints, request validation with Pydantic, role checks, transaction handling, and SQL Server access through `pyodbc`.
- **Database:** SQL Server tables, relationships, views, constraints, and triggers for university and service data.

## Technology Stack

| Layer | Technologies |
|---|---|
| Frontend | Flutter, Dart, Material 3 |
| API | Python, FastAPI, Uvicorn, Pydantic |
| Database | Microsoft SQL Server |
| Database connectivity | `pyodbc`, Microsoft ODBC Driver 17 or 18 for SQL Server |
| HTTP communication | REST, JSON, Dart `http` package |
| QR display | `qr_flutter` |
| Development tools | Visual Studio Code, Android Studio, SQL Server Management Studio (SSMS), Git |

## Project Team

| Team member | Responsibility | Main scope |
|---|---|---|
| **محمد عبدالعال الخباطي** | **Backend Developer** | FastAPI backend, REST endpoints, request validation, business logic, and API-to-database integration. |
| **مصطفي حنفي** | **Database Developer** | SQL Server database design, tables, relationships, constraints, views, triggers, and SQL setup/demo scripts. |
| **زياد جودة** | **Frontend Developer** | Flutter interface, screens, navigation, application state, and frontend integration with the API. |

## Repository Structure

```text
Uni-Project-api-integration/
├── backend/
│   ├── main.py                 # FastAPI application and API endpoints
│   ├── requirements.txt        # Python dependencies
│   └── run_api.bat             # Windows API startup script
├── database/
│   ├── 00_create_database.sql  # Creates the univ_dbs database and schema
│   └── 01_users_passwords_and_demo_data.sql
│                               # Sets demo passwords and inserts demo data
├── lib/
│   ├── constants/              # Shared UI constants
│   ├── models/                 # Dart data models
│   ├── screens/                # Application screens
│   ├── services/               # API client, authentication, and app state
│   └── widgets/                # Reusable UI components
├── assets/                     # Application icon and splash assets
├── android/                    # Android platform project
├── ios/                        # iOS platform project
├── web/                        # Web platform project
├── windows/                    # Windows platform project
├── linux/                      # Linux platform project
├── macos/                      # macOS platform project
├── DOC/                        # Requirements, concept, and diagrams
├── PROJECT_GUIDE.md            # Arabic setup and presentation guide
├── FLUTTER_PROJECT_AUDIT.md    # Flutter codebase audit
├── pubspec.yaml                # Flutter dependencies and configuration
└── README.md                   # Project documentation
```

## Database Overview

The SQL Server database is named **`univ_dbs`**. The schema is organized around university academic records and the services exposed by the application.

The database creation script currently defines:

- **20 tables** covering users, students, professors, faculties, departments, courses, classes, attendance, announcements, restaurants, orders, trips, fees, and payments.
- **3 views** for student attendance, trip availability, and fee status.
- **5 triggers** for automated update and business-rule operations, including order totals and trip capacity.

### Database setup order

Run the following scripts in SQL Server Management Studio (SSMS), in this order:

1. `database/00_create_database.sql`
2. `database/01_users_passwords_and_demo_data.sql`

The first script creates the database and schema. The second script updates demo account password hashes and inserts the data used by the application. Run the database creation script only once unless the database has been removed.

## Getting Started

The instructions below describe a local Windows development setup. Adjust the SQL Server instance and network address if your environment is different.

### Prerequisites

Install the following tools:

- Flutter SDK with a compatible Dart 3.x SDK.
- Python 3 and `pip`.
- Microsoft SQL Server (SQL Server Express is suitable for local development).
- SQL Server Management Studio (SSMS).
- Microsoft ODBC Driver 17 or 18 for SQL Server.
- Android Studio or a browser such as Chrome, depending on the target platform.

### 1. Create and seed the database

1. Start your SQL Server instance.
2. Open SSMS and connect to your instance. The backend's default instance is `localhost\SQLEXPRESS`.
3. Open and execute `database/00_create_database.sql`.
4. Open and execute `database/01_users_passwords_and_demo_data.sql`.

The scripts create and populate the `univ_dbs` database.

### 2. Install and start the backend

Open PowerShell or a terminal at the repository root, then run:

```powershell
cd backend
py -m venv .venv
.\.venv\Scripts\Activate.ps1
py -m pip install -r requirements.txt
py -m uvicorn main:app --host 0.0.0.0 --port 8000 --reload
```

When the server starts, the API is available at:

- **Health check:** `http://localhost:8000/`
- **Interactive Swagger documentation:** `http://localhost:8000/docs`
- **OpenAPI schema:** `http://localhost:8000/openapi.json`

The default database connection settings are:

| Setting | Default |
|---|---|
| `DB_SERVER` | `localhost\SQLEXPRESS` |
| `DB_NAME` | `univ_dbs` |
| `DB_USER` | Empty (Windows Integrated Authentication) |
| `DB_PASSWORD` | Empty |

The backend automatically selects an installed SQL Server ODBC driver from Driver 18, Driver 17, or the legacy SQL Server driver. The Windows account running the API must have permission to access the database when Integrated Authentication is used.

To use SQL Server authentication instead, set `DB_USER` and `DB_PASSWORD` in the backend process environment before starting Uvicorn. Do not commit real database credentials to the repository.

### 3. Install and run the Flutter application

Open a second terminal at the repository root:

```powershell
flutter pub get
flutter run -d chrome
```

To run on a connected Android device or emulator, use `flutter devices` to identify the device and then run `flutter run -d <device-id>`.

### 4. Configure the API address

The Flutter API service uses the following defaults:

| Target | Default API address |
|---|---|
| Android emulator | `http://10.0.2.2:8000` |
| Chrome / web and other non-Android targets | `http://localhost:8000` |
| Physical Android phone | Set `API_URL` to the computer's LAN address |

For a physical phone, connect the phone and development computer to the same Wi-Fi network, allow inbound traffic on port `8000` in the computer's firewall, and start Flutter with your computer's local IP address:

```powershell
flutter run --dart-define=API_URL=http://192.168.1.10:8000
```

Replace `192.168.1.10` with the actual LAN IP address of the computer hosting the backend. Keep the backend running while using the application.

## API Overview

The backend exposes REST endpoints grouped around the following services:

| Area | Representative endpoints |
|---|---|
| Health | `GET /` |
| Accounts | `POST /login`, `POST /register`, `POST /change-password`, `GET /users/{user_id}` |
| Academic data | `GET /students`, `GET /professors`, `GET /faculties`, `GET /departments`, `GET /courses`, `GET /semesters` |
| Classes and schedule | `GET /students/{student_id}/classes`, `GET /professors/{professor_id}/classes`, `GET /users/{user_id}/schedule` |
| Attendance | `POST /lecture-sessions`, `POST /attendance/scan`, `GET /students/{student_id}/attendance`, `GET /sessions/{session_id}/attendance` |
| Announcements | `GET /announcements`, `POST /announcements`, `DELETE /announcements/{announcement_id}` |
| Restaurant and orders | `GET /restaurants`, `GET /restaurants/{restaurant_id}/menu`, `POST /orders`, `GET /students/{student_id}/orders` |
| Trips and bookings | `GET /trips`, `POST /trips/{trip_id}/book`, `GET /students/{student_id}/bookings`, `POST /bookings/{booking_id}/cancel` |
| Fees and payments | `GET /students/{student_id}/fees`, `GET /students/{student_id}/payments`, `POST /payments` |

For request parameters, response schemas, and interactive testing, open the Swagger documentation at `http://localhost:8000/docs` while the backend is running.

## Implementation Status

The repository contains both implemented database-backed workflows and additional UI screens that currently use local/demo data.

**Database-backed workflows:** authentication, student academic information, schedule, attendance, announcements, restaurant menus and orders, trips and bookings, and fee/payment records.

**Screens still using demonstration/local data:** grades, digital library, exams, inquiries/complaints, notifications, and wallet-related information. Extending the database and API to support these areas is future work.

## Security and Current Limitations

This repository is an academic development project and should not be treated as production-ready without further security work.

- Passwords are currently hashed with **SHA-256 without a per-password salt**. Production systems should use a dedicated password-hashing algorithm such as Argon2id or bcrypt with appropriate parameters.
- The API does not currently implement a complete JWT-based authentication and session-management flow.
- CORS is configured to allow all origins for development; production deployments should restrict allowed origins.
- Local development uses HTTP. A deployed environment should use HTTPS.
- Attendance currently accepts the QR token through the app's implemented input flow; a complete camera-based QR scanner is future work.
- Payment records are stored in the database, but no external payment gateway is integrated.
- Several secondary screens still use local/demo data and need backend/database integration.
- The checked-in backend configuration defaults to a local SQL Server instance. No cloud deployment configuration is included in this repository.

## Project Documentation

Additional project material is available in the repository:

- [Project concept and tools](DOC/CONCEPT_AND_TOOLS.md)
- [Functional and non-functional requirements](DOC/Requirements.md)
- [Class diagram](DOC/Class%20Diagram.puml)
- [Use-case diagram](DOC/Use%20Case%20Diagram.jpg)
- [State diagram](DOC/State%20Diagram.jpg)
- [Arabic project setup and presentation guide](PROJECT_GUIDE.md)
- [Flutter project audit](FLUTTER_PROJECT_AUDIT.md)

---

**Project:** University Services App  
**Backend:** FastAPI + Python  
**Database:** Microsoft SQL Server  
**Frontend:** Flutter + Dart
