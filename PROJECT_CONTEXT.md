# PROJECT_CONTEXT.md

## 1. Executive Summary
This document provides a comprehensive architectural and technical overview of the University Management Mobile Application. The project is currently a **high-fidelity Flutter prototype** with a corresponding **FastAPI backend prototype**. While the UI/UX is well-developed, the application is not production-ready, lacking persistent storage, real network integration, security implementation, and automated testing.

## 2. Project Goals and Business Logic
- **Goal**: Centralize fragmented university services into a single mobile interface for students.
- **Key Features**: Student login, attendance tracking (QR), grades viewing, course scheduling, library access, restaurant ordering, trip booking, fees management, and announcements.
- **Target Audience**: University students, administrators, and service providers.

## 3. Technology Stack
- **Frontend**: Flutter (Dart 3.x)
- **Backend**: Python (FastAPI, `pyodbc` for SQL Server connectivity)
- **Database**: SQL Server
- **Development Tools**: VS Code, Git, Figma, Draw.io

## 4. System Architecture
The system follows a two-tier architectural pattern during development:
1.  **Client Tier**: Flutter mobile app.
2.  **Server Tier**: FastAPI instance acting as a wrapper around a SQL Server database.
*Note: Currently, the Flutter app communicates with mock data in `app_state.dart` rather than the live API defined in `main_api_univ.ipynb`.*

## 5. Complete Directory Structure
- `lib/`: Flutter source code.
  - `screens/`: UI pages.
  - `widgets/`: Reusable UI components.
  - `services/`: `AppState` (monolithic state holder), `AuthService` (mock), `RestaurantService` (mock).
  - `models/`: Data entities.
  - `constants/`: Configuration (colors, etc.).
- `DOC/`: Project planning and documentation.
- `ERD & Database/`: Links to database schema files.
- `main_api_univ.ipynb`: FastAPI backend implementation.
- `flutter_api_sql.ipynb`: Proposed API client implementation.

## 6. Frontend Architecture
- **State Management**: Monolithic singleton `AppState` (extends `ChangeNotifier`).
- **Navigation**: Ad-hoc, direct route management.
- **Design System**: Partially implemented using `ThemeData` and custom `AppColors`.

## 7. Backend Architecture
- **Framework**: FastAPI.
- **DB Driver**: `pyodbc` for MS SQL Server.
- **Structure**: All endpoints defined in `main_api_univ.ipynb`.
- **Security**: Basic, insecure (hardcoded password checks in demo).

## 8. Database Architecture
Based on queries in `main_api_univ.ipynb`, the schema includes:
- `users`, `students`, `professors`, `faculties`, `departments`, `courses`, `enrollments`
- `lecture_sessions`, `attendance`
- `announcements`
- `restaurants`, `menu_items`, `orders`, `order_items`
- `trips`, `trip_bookings`
- `payments`, `student_fees`

### ER Diagram (Conceptual)
```mermaid
erDiagram
    STUDENT ||--o{ ENROLLMENT : has
    STUDENT ||--o{ ATTENDANCE : makes
    STUDENT ||--o{ ORDER : places
    STUDENT ||--o{ BOOKING : makes
    COURSE ||--o{ CLASS : has
    RESTAURANT ||--o{ MENU_ITEM : offers
    RESTAURANT ||--o{ ORDER : receives
    TRIP ||--o{ BOOKING : receives
```

## 9. API Reference (Partial)
| Method | Endpoint | Purpose | Authentication |
|---|---|---|---|
| POST | `/login` | Authenticate user | No |
| POST | `/attendance/scan` | Check-in | No |
| GET | `/announcements` | Get announcements | No |
| GET | `/restaurants` | List restaurants | No |
| POST | `/orders` | Create order | No |
| POST | `/trips/{id}/book` | Book trip | No |

## 10. End-to-End Data Flows
### QR Attendance Scan
1.  **Flutter Screen (`AttendanceScreen`)**: User scans QR.
2.  **API Endpoint (`/attendance/scan`)**: Sends `student_id` and `qr_token`.
3.  **Backend (`main_api_univ.ipynb`)**: Validates token, checks check-in status, inserts into `attendance` table.
4.  **Response**: 200 OK or 400/404 error.

## 11. Feature Implementation Matrix
| Feature | Frontend | Backend | Database | Integrated | Status |
|---|---|---|---|---|---|
| Login | UI | Implemented | Yes | No | Backend Only |
| Attendance | UI | Implemented | Yes | No | Backend Only |

## 12. Security Audit
- **Findings**: Severe vulnerabilities. No encryption at rest or transit. Hardcoded password check. No JWT/Token auth. Plaintext sensitive info in RAM.
- **Risk**: Critical.

## 13. Dependencies and Configuration
- **Flutter**: Flutter 3.x
- **Backend**: FastAPI, `pyodbc`, `pydantic`.
- **App**: `qr_flutter`.

## 14. Running the Project
- **Frontend**: `flutter run`. Requires configuring the base URL in `ApiService`.
- **Backend**: `uvicorn main:app --reload` (requires notebook content exported to `main.py`).

## 15. Testing and Quality Assurance
- **Coverage**: Near zero. Only one widget smoke test.

## 16. Known Issues and Technical Debt
- **Issues**: See `FLUTTER_PROJECT_AUDIT.md`.
- **Debt**: Monolithic `AppState` God class, lack of repository pattern, lack of real DB integration in Flutter.

## 17. Recommended Improvements
1.  **Security**: Implement proper JWT auth and password hashing.
2.  **Architecture**: Break down `AppState` into Bloc/Cubit features.
3.  **Persistence**: Integrate SQLite and secure storage.

## 18. Future Development Roadmap
1.  **Phase 1**: Critical fixes (Authentication, security).
2.  **Phase 2**: Architecture refactoring (Separation of concerns).
3.  **Phase 3**: Feature completion (API integration).

## 19. Important Files Reference
- `lib/services/app_state.dart`
- `main_api_univ.ipynb`

## 20. Unknowns and Items Requiring Verification
- Database DDL script (referenced via URL only).
