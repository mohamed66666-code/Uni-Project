"""
University App REST API  —  FastAPI + SQL Server (database: univ_dbs)

Run (from the backend folder):
    pip install -r requirements.txt
    uvicorn main:app --host 0.0.0.0 --port 8000 --reload

Docs / try every endpoint in the browser:
    http://localhost:8000/docs

Connection settings can be changed with environment variables:
    DB_SERVER   (default: localhost\\SQLEXPRESS)
    DB_NAME     (default: univ_dbs)
    DB_USER / DB_PASSWORD  (leave empty to use Windows authentication)
"""

import hashlib
import hmac
import os
import re
import struct
import uuid
from contextlib import contextmanager
from datetime import datetime, timedelta, timezone
from typing import List, Optional

import pyodbc
from fastapi import FastAPI, HTTPException
from fastapi.middleware.cors import CORSMiddleware
from pydantic import BaseModel, Field

# ---------------------------------------------------------------------
# Database connection
# ---------------------------------------------------------------------

DB_SERVER = os.getenv("DB_SERVER", r"localhost\SQLEXPRESS")
DB_NAME = os.getenv("DB_NAME", "univ_dbs")
DB_USER = os.getenv("DB_USER", "")
DB_PASSWORD = os.getenv("DB_PASSWORD", "")


def _pick_driver() -> str:
    installed = pyodbc.drivers()
    for name in ("ODBC Driver 18 for SQL Server", "ODBC Driver 17 for SQL Server", "SQL Server"):
        if name in installed:
            return name
    raise RuntimeError(f"No SQL Server ODBC driver found. Installed: {installed}")


DRIVER = _pick_driver()
CONN_STR = f"DRIVER={{{DRIVER}}};SERVER={DB_SERVER};DATABASE={DB_NAME};TrustServerCertificate=yes;"
CONN_STR += f"UID={DB_USER};PWD={DB_PASSWORD};" if DB_USER else "Trusted_Connection=yes;"


def _datetimeoffset(value: bytes) -> datetime:
    """pyodbc cannot read SQL Server datetimeoffset (type -155) without this."""
    y, mo, d, h, mi, s, ns, tz_h, tz_m = struct.unpack("<6hI2h", value)
    return datetime(y, mo, d, h, mi, s, ns // 1000, timezone(timedelta(hours=tz_h, minutes=tz_m)))


def get_conn() -> pyodbc.Connection:
    conn = pyodbc.connect(CONN_STR, timeout=10)
    conn.add_output_converter(-155, _datetimeoffset)
    return conn


def _sql_error_message(e: pyodbc.Error) -> str:
    raw = str(e.args[1]) if len(e.args) > 1 else str(e)
    if "2627" in raw or "2601" in raw or "UNIQUE KEY" in raw or "duplicate key" in raw:
        return "This record already exists"
    if "FOREIGN KEY" in raw:
        return "Referenced record does not exist"
    if "CHECK constraint" in raw:
        return "Invalid value (rejected by database rule)"
    msg = raw.split("]")[-1]                     # drop "[Microsoft][ODBC ...][SQL Server]"
    msg = re.sub(r"\s*\(\d+\)\s*\(SQL\w+\)\s*$", "", msg)   # drop "(50002) (SQLExecDirectW)"
    return msg.strip() or "Database error"


@contextmanager
def transaction():
    """Open a connection, give a cursor, commit on success, rollback on error."""
    conn = get_conn()
    try:
        cur = conn.cursor()
        yield cur
        conn.commit()
    except pyodbc.Error as e:
        conn.rollback()
        raise HTTPException(status_code=400, detail=_sql_error_message(e))
    except Exception:
        conn.rollback()
        raise
    finally:
        conn.close()


def _rows(cur) -> list:
    if cur.description is None:
        return []
    cols = [c[0] for c in cur.description]
    return [dict(zip(cols, row)) for row in cur.fetchall()]


def fetch_all(sql: str, params: tuple = ()) -> list:
    with transaction() as cur:
        cur.execute(sql, params)
        return _rows(cur)


def fetch_one(sql: str, params: tuple = ()):
    rows = fetch_all(sql, params)
    return rows[0] if rows else None


def insert_get_id(cur, sql: str, params: tuple = ()) -> int:
    """INSERT then return the new IDENTITY value (works with tables that have triggers)."""
    cur.execute("SET NOCOUNT ON; " + sql + "; SELECT CAST(SCOPE_IDENTITY() AS int);", params)
    return cur.fetchone()[0]


def hash_password(password: str) -> str:
    """Same as SQL: CONVERT(nvarchar(64), HASHBYTES('SHA2_256', 'password'), 2)"""
    return hashlib.sha256(password.encode("utf-8")).hexdigest().upper()


def require_role(user_id: int, *roles: str):
    user = fetch_one("SELECT role FROM users WHERE user_id = ? AND is_active = 1", (user_id,))
    if not user or user["role"] not in roles:
        raise HTTPException(status_code=403, detail=f"Only {', '.join(roles)} can do this")


def require_student(student_id: int):
    if not fetch_one("SELECT 1 AS x FROM students WHERE student_id = ?", (student_id,)):
        raise HTTPException(status_code=404, detail="Student not found")


# ---------------------------------------------------------------------
# App
# ---------------------------------------------------------------------

app = FastAPI(title="University API", version="2.0")

app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_methods=["*"],
    allow_headers=["*"],
)

PROFILE_SQL = """
    SELECT u.user_id, u.full_name, u.email, u.phone, u.role, u.is_active,
           s.student_id, s.student_code, s.academic_level, s.enrollment_year,
           d.department_id, d.name AS department_name,
           f.faculty_id, f.name AS faculty_name, f.code AS faculty_code
    FROM users u
    LEFT JOIN students s    ON s.student_id = u.user_id
    LEFT JOIN professors p  ON p.professor_id = u.user_id
    LEFT JOIN departments d ON d.department_id = COALESCE(s.department_id, p.department_id)
    LEFT JOIN faculties f   ON f.faculty_id = d.faculty_id
"""


@app.get("/")
def health():
    row = fetch_one("SELECT DB_NAME() AS db, COUNT(*) AS users FROM users")
    return {"status": "ok", "database": row["db"], "users": row["users"], "driver": DRIVER}


# ---------- Request models ----------

class LoginRequest(BaseModel):
    email: str
    password: str


class RegisterRequest(BaseModel):
    full_name: str = Field(min_length=3, max_length=150)
    email: str = Field(min_length=5, max_length=150)
    password: str = Field(min_length=6, max_length=100)
    phone: Optional[str] = None
    student_code: str = Field(min_length=3, max_length=20)
    department_id: int
    academic_level: int = Field(1, ge=1, le=7)
    enrollment_year: int = Field(default_factory=lambda: datetime.now().year)


class ChangePasswordRequest(BaseModel):
    user_id: int
    old_password: str
    new_password: str = Field(min_length=6, max_length=100)


class LectureSessionRequest(BaseModel):
    professor_id: int
    class_id: int
    minutes_valid: int = Field(15, ge=1, le=240)
    duration_minutes: int = Field(120, ge=15, le=300)
    room: Optional[str] = None


class ScanRequest(BaseModel):
    student_id: int
    qr_token: str


class AnnouncementRequest(BaseModel):
    author_id: int
    faculty_id: Optional[int] = None      # None = whole university
    title: str = Field(min_length=1, max_length=200)
    body: str = Field(min_length=1)
    image_url: Optional[str] = None
    is_pinned: bool = False
    expires_at: Optional[datetime] = None


class OrderItem(BaseModel):
    item_id: int = Field(alias="menu_item_id")   # app may send either name
    quantity: int = Field(ge=1, le=50)

    model_config = {"populate_by_name": True}


class OrderRequest(BaseModel):
    student_id: int
    restaurant_id: int
    items: List[OrderItem]


class TripRequest(BaseModel):
    created_by: int
    title: str
    destination: str
    description: Optional[str] = None
    departure_time: datetime
    return_time: datetime
    meeting_point: Optional[str] = None
    price: float = Field(0, ge=0)
    capacity: int = Field(ge=1)


class BookingRequest(BaseModel):
    student_id: int
    seats: int = Field(1, ge=1, le=5)


class PaymentRequest(BaseModel):
    fee_id: int = Field(alias="student_fee_id")  # app may send either name
    amount: float = Field(gt=0)
    method: str = Field("wallet", pattern="^(cash|card|wallet|bank_transfer)$")

    model_config = {"populate_by_name": True}


# =====================================================================
# 1) Accounts
# =====================================================================

@app.post("/login")
def login(body: LoginRequest):
    user = fetch_one(
        "SELECT user_id, password_hash, is_active FROM users WHERE email = ?",
        (body.email.strip().lower(),),
    )
    if not user or not hmac.compare_digest(
        user["password_hash"].upper(), hash_password(body.password)
    ):
        raise HTTPException(status_code=401, detail="Wrong email or password")
    if not user["is_active"]:
        raise HTTPException(status_code=403, detail="This account is disabled")
    return fetch_one(PROFILE_SQL + " WHERE u.user_id = ?", (user["user_id"],))


@app.post("/register")
def register(body: RegisterRequest):
    """Requirement 1: students can create accounts."""
    with transaction() as cur:
        user_id = insert_get_id(
            cur,
            "INSERT INTO users (full_name, email, phone, password_hash, role) VALUES (?, ?, ?, ?, 'student')",
            (body.full_name.strip(), body.email.strip().lower(), body.phone, hash_password(body.password)),
        )
        cur.execute(
            "INSERT INTO students (student_id, student_code, department_id, academic_level, enrollment_year) "
            "VALUES (?, ?, ?, ?, ?)",
            (user_id, body.student_code, body.department_id, body.academic_level, body.enrollment_year),
        )
    return fetch_one(PROFILE_SQL + " WHERE u.user_id = ?", (user_id,))


@app.post("/change-password")
def change_password(body: ChangePasswordRequest):
    user = fetch_one("SELECT password_hash FROM users WHERE user_id = ?", (body.user_id,))
    if not user or user["password_hash"].upper() != hash_password(body.old_password):
        raise HTTPException(status_code=401, detail="Old password is wrong")
    with transaction() as cur:
        cur.execute("UPDATE users SET password_hash = ? WHERE user_id = ?",
                    (hash_password(body.new_password), body.user_id))
    return {"message": "Password changed"}


@app.get("/users/{user_id}")
def get_user(user_id: int):
    user = fetch_one(PROFILE_SQL + " WHERE u.user_id = ?", (user_id,))
    if not user:
        raise HTTPException(status_code=404, detail="User not found")
    return user


# =====================================================================
# 2) Academic data
# =====================================================================

@app.get("/students")
def get_students():
    return fetch_all(PROFILE_SQL + " WHERE u.role = 'student' ORDER BY u.full_name")


@app.get("/students/{student_id}")
def get_student(student_id: int):
    student = fetch_one(PROFILE_SQL + " WHERE s.student_id = ?", (student_id,))
    if not student:
        raise HTTPException(status_code=404, detail="Student not found")
    return student


@app.get("/professors")
def get_professors():
    return fetch_all(
        """SELECT p.professor_id, u.full_name, u.email, p.academic_title, d.name AS department_name
           FROM professors p JOIN users u ON u.user_id = p.professor_id
           JOIN departments d ON d.department_id = p.department_id"""
    )


@app.get("/faculties")
def get_faculties():
    return fetch_all("SELECT * FROM faculties ORDER BY name")


@app.get("/departments")
def get_departments(faculty_id: Optional[int] = None):
    if faculty_id:
        return fetch_all("SELECT * FROM departments WHERE faculty_id = ? ORDER BY name", (faculty_id,))
    return fetch_all("SELECT * FROM departments ORDER BY name")


@app.get("/courses")
def get_courses():
    return fetch_all("SELECT * FROM courses ORDER BY code")


@app.get("/semesters")
def get_semesters():
    return fetch_all("SELECT * FROM semesters ORDER BY start_date DESC")


CLASS_SQL = """
    SELECT cl.class_id, cl.section, co.course_id, co.code AS course_code, co.name AS course_name,
           co.credit_hours, sm.semester_id, sm.name AS semester_name,
           cl.professor_id, u.full_name AS professor_name
    FROM classes cl
    JOIN courses co   ON co.course_id = cl.course_id
    JOIN semesters sm ON sm.semester_id = cl.semester_id
    JOIN users u      ON u.user_id = cl.professor_id
"""


@app.get("/students/{student_id}/classes")
def get_student_classes(student_id: int):
    return fetch_all(
        CLASS_SQL + " JOIN enrollments e ON e.class_id = cl.class_id WHERE e.student_id = ? ORDER BY co.code",
        (student_id,),
    )


@app.get("/users/{user_id}/schedule")
def get_schedule(user_id: int):
    """Lecture times of the user's classes (student: enrolled, professor: teaches).
    One row per class + weekday + time, with the weekday name computed in Python."""
    rows = fetch_all(
        """SELECT ls.class_id, ls.session_date, ls.start_time, ls.end_time, ls.room,
                  co.code AS course_code, co.name AS course_name, cl.section,
                  u.full_name AS professor_name
           FROM lecture_sessions ls
           JOIN classes cl ON cl.class_id = ls.class_id
           JOIN courses co ON co.course_id = cl.course_id
           JOIN users u    ON u.user_id = cl.professor_id
           WHERE cl.professor_id = ?
              OR ls.class_id IN (SELECT class_id FROM enrollments WHERE student_id = ?)
           ORDER BY ls.session_date DESC""",
        (user_id, user_id),
    )
    days = ["Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday", "Sunday"]
    seen, result = set(), []
    for r in rows:
        key = (r["class_id"], r["session_date"].weekday(), r["start_time"])
        if key in seen:
            continue
        seen.add(key)
        r["weekday"] = days[r["session_date"].weekday()]
        result.append(r)
    return sorted(result, key=lambda r: (r["session_date"].weekday(), r["start_time"]))


@app.get("/professors/{professor_id}/classes")
def get_professor_classes(professor_id: int):
    return fetch_all(CLASS_SQL + " WHERE cl.professor_id = ? ORDER BY co.code", (professor_id,))


# =====================================================================
# 3) Attendance (QR)
# =====================================================================

@app.post("/lecture-sessions")
def open_lecture_session(body: LectureSessionRequest):
    """Professor opens a lecture -> returns qr_token to show as a QR code."""
    cls = fetch_one("SELECT professor_id FROM classes WHERE class_id = ?", (body.class_id,))
    if not cls:
        raise HTTPException(status_code=404, detail="Class not found")
    if cls["professor_id"] != body.professor_id:
        raise HTTPException(status_code=403, detail="This class belongs to another professor")

    now = datetime.now().astimezone()
    end = now + timedelta(minutes=body.duration_minutes)
    if end.date() != now.date():
        end = now.replace(hour=23, minute=59, second=0, microsecond=0)
    with transaction() as cur:
        session_id = insert_get_id(
            cur,
            """INSERT INTO lecture_sessions (class_id, session_date, start_time, end_time, room, qr_expires_at)
               VALUES (?, CAST(SYSDATETIMEOFFSET() AS date), ?, ?, ?,
                       DATEADD(MINUTE, ?, SYSDATETIMEOFFSET()))""",
            (body.class_id, now.strftime("%H:%M:%S"), end.strftime("%H:%M:%S"), body.room, body.minutes_valid),
        )
    return fetch_one("SELECT * FROM lecture_sessions WHERE session_id = ?", (session_id,))


@app.get("/classes/{class_id}/sessions")
def get_class_sessions(class_id: int):
    return fetch_all(
        """SELECT ls.*, (SELECT COUNT(*) FROM attendance a WHERE a.session_id = ls.session_id) AS attendees
           FROM lecture_sessions ls WHERE ls.class_id = ? ORDER BY ls.session_date DESC, ls.start_time DESC""",
        (class_id,),
    )


@app.get("/sessions/{session_id}/attendance")
def get_session_attendance(session_id: int):
    return fetch_all(
        """SELECT a.student_id, u.full_name, s.student_code, a.status, a.recorded_at
           FROM attendance a
           JOIN students s ON s.student_id = a.student_id
           JOIN users u    ON u.user_id = a.student_id
           WHERE a.session_id = ? ORDER BY a.recorded_at""",
        (session_id,),
    )


@app.post("/attendance/scan")
def scan_qr(body: ScanRequest):
    # Accept the full token (from the QR) or its first 8 characters (typed by hand)
    raw = body.qr_token.strip()
    if re.fullmatch(r"[0-9a-fA-F]{8}", raw):
        where, param = "CONVERT(char(36), ls.qr_token) LIKE ?", raw.upper() + "-%"
    else:
        try:
            where, param = "ls.qr_token = ?", str(uuid.UUID(raw))
        except ValueError:
            raise HTTPException(status_code=400, detail="Invalid QR code")

    session = fetch_one(
        f"""SELECT TOP 1 ls.session_id, ls.class_id, co.name AS course_name,
                  CASE WHEN ls.qr_expires_at < SYSDATETIMEOFFSET() THEN 1 ELSE 0 END AS expired
           FROM lecture_sessions ls
           JOIN classes cl ON cl.class_id = ls.class_id
           JOIN courses co ON co.course_id = cl.course_id
           WHERE {where}
           ORDER BY ls.qr_expires_at DESC""",
        (param,),
    )
    if not session:
        raise HTTPException(status_code=404, detail="Invalid QR code")
    if session["expired"]:
        raise HTTPException(status_code=400, detail="This QR code has expired")
    if not fetch_one("SELECT 1 AS x FROM enrollments WHERE student_id = ? AND class_id = ?",
                     (body.student_id, session["class_id"])):
        raise HTTPException(status_code=403, detail="You are not enrolled in this class")
    if fetch_one("SELECT 1 AS x FROM attendance WHERE session_id = ? AND student_id = ?",
                 (session["session_id"], body.student_id)):
        raise HTTPException(status_code=400, detail="Already checked in")

    with transaction() as cur:
        cur.execute("INSERT INTO attendance (session_id, student_id, status) VALUES (?, ?, 'present')",
                    (session["session_id"], body.student_id))
    return {"message": "Attendance recorded", "session_id": session["session_id"],
            "course_name": session["course_name"]}


@app.get("/students/{student_id}/attendance")
def get_attendance(student_id: int):
    return fetch_all("SELECT * FROM v_student_attendance WHERE student_id = ? ORDER BY course_code", (student_id,))


# =====================================================================
# 4) Announcements
# =====================================================================

@app.get("/announcements")
def get_announcements(faculty_id: Optional[int] = None):
    # faculty_id NULL = announcement for the whole university
    return fetch_all(
        """SELECT a.*, u.full_name AS author_name, f.name AS faculty_name
           FROM announcements a
           JOIN users u ON u.user_id = a.author_id
           LEFT JOIN faculties f ON f.faculty_id = a.faculty_id
           WHERE (a.faculty_id IS NULL OR a.faculty_id = ?)
             AND (a.expires_at IS NULL OR a.expires_at > SYSDATETIMEOFFSET())
           ORDER BY a.is_pinned DESC, a.published_at DESC""",
        (faculty_id,),
    )


@app.post("/announcements")
def create_announcement(body: AnnouncementRequest):
    require_role(body.author_id, "admin", "professor")
    with transaction() as cur:
        new_id = insert_get_id(
            cur,
            """INSERT INTO announcements (author_id, faculty_id, title, body, image_url, is_pinned, expires_at)
               VALUES (?, ?, ?, ?, ?, ?, ?)""",
            (body.author_id, body.faculty_id, body.title, body.body, body.image_url, body.is_pinned, body.expires_at),
        )
    return fetch_one("SELECT * FROM announcements WHERE announcement_id = ?", (new_id,))


@app.delete("/announcements/{announcement_id}")
def delete_announcement(announcement_id: int, user_id: int):
    require_role(user_id, "admin")
    with transaction() as cur:
        cur.execute("DELETE FROM announcements WHERE announcement_id = ?", (announcement_id,))
        if cur.rowcount == 0:
            raise HTTPException(status_code=404, detail="Announcement not found")
    return {"message": "Announcement deleted"}


# =====================================================================
# 5) Restaurant
# =====================================================================

@app.get("/restaurants")
def get_restaurants():
    return fetch_all("SELECT * FROM restaurants ORDER BY name")


@app.get("/restaurants/{restaurant_id}/menu")
def get_menu(restaurant_id: int):
    return fetch_all(
        "SELECT * FROM menu_items WHERE restaurant_id = ? ORDER BY category, name", (restaurant_id,)
    )


@app.post("/orders")
def create_order(body: OrderRequest):
    if not body.items:
        raise HTTPException(status_code=400, detail="Order is empty")
    require_student(body.student_id)

    restaurant = fetch_one("SELECT is_open FROM restaurants WHERE restaurant_id = ?", (body.restaurant_id,))
    if not restaurant:
        raise HTTPException(status_code=404, detail="Restaurant not found")
    if not restaurant["is_open"]:
        raise HTTPException(status_code=400, detail="Restaurant is closed")

    # Same item twice in the request -> add the quantities (order_items PK is order_id + item_id)
    quantities: dict = {}
    for it in body.items:
        quantities[it.item_id] = quantities.get(it.item_id, 0) + it.quantity

    with transaction() as cur:
        order_id = insert_get_id(
            cur, "INSERT INTO orders (student_id, restaurant_id) VALUES (?, ?)",
            (body.student_id, body.restaurant_id),
        )
        for item_id, qty in quantities.items():
            # price is copied at order time; trigger trg_order_items_total updates orders.total_amount
            cur.execute(
                """INSERT INTO order_items (order_id, item_id, quantity, unit_price)
                   SELECT ?, item_id, ?, price FROM menu_items
                   WHERE item_id = ? AND restaurant_id = ? AND is_available = 1""",
                (order_id, qty, item_id, body.restaurant_id),
            )
            if cur.rowcount == 0:
                raise HTTPException(status_code=400, detail=f"Menu item {item_id} is not available")
    return get_order(order_id)


@app.get("/orders/{order_id}")
def get_order(order_id: int):
    order = fetch_one(
        """SELECT o.*, r.name AS restaurant_name FROM orders o
           JOIN restaurants r ON r.restaurant_id = o.restaurant_id WHERE o.order_id = ?""",
        (order_id,),
    )
    if not order:
        raise HTTPException(status_code=404, detail="Order not found")
    order["items"] = fetch_all(
        """SELECT oi.item_id, m.name, oi.quantity, oi.unit_price, oi.quantity * oi.unit_price AS line_total
           FROM order_items oi JOIN menu_items m ON m.item_id = oi.item_id WHERE oi.order_id = ?""",
        (order_id,),
    )
    return order


@app.get("/students/{student_id}/orders")
def get_student_orders(student_id: int):
    return fetch_all(
        """SELECT o.*, r.name AS restaurant_name FROM orders o
           JOIN restaurants r ON r.restaurant_id = o.restaurant_id
           WHERE o.student_id = ? ORDER BY o.created_at DESC""",
        (student_id,),
    )


# =====================================================================
# 6) Trips
# =====================================================================

TRIPS_SQL = """
    SELECT t.*, v.booked_seats, v.available_seats
    FROM trips t JOIN v_trip_availability v ON v.trip_id = t.trip_id
"""


@app.get("/trips")
def get_trips():
    return fetch_all(TRIPS_SQL + " ORDER BY t.departure_time")


@app.get("/trips/{trip_id}")
def get_trip(trip_id: int):
    trip = fetch_one(TRIPS_SQL + " WHERE t.trip_id = ?", (trip_id,))
    if not trip:
        raise HTTPException(status_code=404, detail="Trip not found")
    return trip


@app.post("/trips")
def create_trip(body: TripRequest):
    require_role(body.created_by, "admin")
    with transaction() as cur:
        trip_id = insert_get_id(
            cur,
            """INSERT INTO trips (created_by, title, destination, description, departure_time, return_time,
                                  meeting_point, price, capacity)
               VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)""",
            (body.created_by, body.title, body.destination, body.description, body.departure_time,
             body.return_time, body.meeting_point, body.price, body.capacity),
        )
    return get_trip(trip_id)


@app.post("/trips/{trip_id}/book")
def book_trip(trip_id: int, body: BookingRequest):
    require_student(body.student_id)
    trip = get_trip(trip_id)  # 404 if missing
    if trip["departure_time"] <= datetime.now(timezone.utc):
        raise HTTPException(status_code=400, detail="This trip has already departed")
    if fetch_one("SELECT 1 AS x FROM trip_bookings WHERE trip_id = ? AND student_id = ?",
                 (trip_id, body.student_id)):
        raise HTTPException(status_code=400, detail="You already booked this trip")
    # trigger trg_trip_capacity rejects the booking if the trip is full / not open
    with transaction() as cur:
        booking_id = insert_get_id(
            cur, "INSERT INTO trip_bookings (trip_id, student_id, seats) VALUES (?, ?, ?)",
            (trip_id, body.student_id, body.seats),
        )
    return {"message": "Booking confirmed", "booking_id": booking_id}


@app.get("/students/{student_id}/bookings")
def get_student_bookings(student_id: int):
    return fetch_all(
        """SELECT b.*, t.title, t.destination, t.departure_time, t.price, b.seats * t.price AS total_price
           FROM trip_bookings b JOIN trips t ON t.trip_id = b.trip_id
           WHERE b.student_id = ? ORDER BY t.departure_time""",
        (student_id,),
    )


@app.post("/bookings/{booking_id}/cancel")
def cancel_booking(booking_id: int):
    with transaction() as cur:
        cur.execute("UPDATE trip_bookings SET status = 'cancelled' WHERE booking_id = ? AND status = 'confirmed'",
                    (booking_id,))
        if cur.rowcount == 0:
            raise HTTPException(status_code=404, detail="No active booking with this id")
    return {"message": "Booking cancelled"}


@app.get("/trips/{trip_id}/bookings")
def get_trip_bookings(trip_id: int):
    """Requirement 8: admin views bookings of a trip."""
    return fetch_all(
        """SELECT b.*, u.full_name, s.student_code FROM trip_bookings b
           JOIN users u ON u.user_id = b.student_id
           JOIN students s ON s.student_id = b.student_id
           WHERE b.trip_id = ? ORDER BY b.booked_at""",
        (trip_id,),
    )


# =====================================================================
# 7) Fees & payments
# =====================================================================

@app.get("/students/{student_id}/fees")
def get_fees(student_id: int):
    return fetch_all("SELECT * FROM v_fee_status WHERE student_id = ? ORDER BY due_date", (student_id,))


@app.get("/students/{student_id}/payments")
def get_student_payments(student_id: int):
    return fetch_all(
        """SELECT p.*, ft.name AS fee_type FROM payments p
           JOIN student_fees f ON f.fee_id = p.fee_id
           JOIN fee_types ft ON ft.fee_type_id = f.fee_type_id
           WHERE f.student_id = ? ORDER BY p.paid_at DESC""",
        (student_id,),
    )


@app.post("/payments")
def pay(body: PaymentRequest):
    fee = fetch_one("SELECT remaining_amount FROM v_fee_status WHERE fee_id = ?", (body.fee_id,))
    if not fee:
        raise HTTPException(status_code=404, detail="Fee not found")
    if fee["remaining_amount"] <= 0:
        raise HTTPException(status_code=400, detail="This fee is already paid")
    if body.amount > float(fee["remaining_amount"]):
        raise HTTPException(status_code=400,
                            detail=f"Amount is more than the remaining {fee['remaining_amount']}")

    ref = "TXN-" + uuid.uuid4().hex[:12].upper()
    with transaction() as cur:
        payment_id = insert_get_id(
            cur, "INSERT INTO payments (fee_id, amount, method, transaction_ref) VALUES (?, ?, ?, ?)",
            (body.fee_id, body.amount, body.method, ref),
        )
    return {"message": "Payment recorded", "payment_id": payment_id, "transaction_ref": ref,
            "fee": fetch_one("SELECT * FROM v_fee_status WHERE fee_id = ?", (body.fee_id,))}
