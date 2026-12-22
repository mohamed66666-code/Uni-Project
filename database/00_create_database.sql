-- univ_dbs - database creation script (SQL Server)
-- Run this file first, then 01_users_passwords_and_demo_data.sql
-- (sets real passwords = 123456 and adds the demo data the app uses).

CREATE DATABASE univ_dbs;
GO


USE univ_dbs;


-- ==================================================================
-- 1. Academic structure
-- ==================================================================
CREATE TABLE faculties (
    faculty_id INT IDENTITY(1,1) PRIMARY KEY,
    name       NVARCHAR(150) NOT NULL UNIQUE,
    code       NVARCHAR(10)  NOT NULL UNIQUE
);

CREATE TABLE departments (
    department_id INT IDENTITY(1,1) PRIMARY KEY,
    faculty_id    INT NOT NULL REFERENCES faculties(faculty_id),
    name          NVARCHAR(150) NOT NULL,
    CONSTRAINT uq_departments_name UNIQUE (faculty_id, name)
);

-- ==================================================================
-- 2. Users and roles
-- One login table for everyone; role-specific data lives in child tables
-- Password hashing (bcrypt or similar) is done in the API, not in SQL
-- ==================================================================
CREATE TABLE users (
    user_id       INT IDENTITY(1,1) PRIMARY KEY,
    full_name     NVARCHAR(150) NOT NULL,
    email         NVARCHAR(150) NOT NULL UNIQUE,
    phone         NVARCHAR(20),
    password_hash NVARCHAR(255) NOT NULL,
    role          NVARCHAR(20)  NOT NULL
                  CHECK (role IN ('student', 'professor', 'admin', 'service_provider')),
    is_active     BIT NOT NULL DEFAULT 1,
    created_at    DATETIMEOFFSET NOT NULL DEFAULT SYSDATETIMEOFFSET(),
    updated_at    DATETIMEOFFSET NOT NULL DEFAULT SYSDATETIMEOFFSET()
);

CREATE TABLE students (
    student_id      INT PRIMARY KEY REFERENCES users(user_id) ON DELETE CASCADE,
    student_code    NVARCHAR(20) NOT NULL UNIQUE,
    department_id   INT NOT NULL REFERENCES departments(department_id),
    academic_level  SMALLINT NOT NULL CHECK (academic_level BETWEEN 1 AND 7),
    enrollment_year SMALLINT NOT NULL
);

CREATE TABLE professors (
    professor_id   INT PRIMARY KEY REFERENCES users(user_id) ON DELETE CASCADE,
    department_id  INT NOT NULL REFERENCES departments(department_id),
    academic_title NVARCHAR(50)
);

-- ==================================================================
-- 3. Courses, classes and enrollments
-- A course is the subject; a class is one offering of it in a semester
-- ==================================================================
CREATE TABLE courses (
    course_id     INT IDENTITY(1,1) PRIMARY KEY,
    department_id INT NOT NULL REFERENCES departments(department_id),
    code          NVARCHAR(20)  NOT NULL UNIQUE,
    name          NVARCHAR(150) NOT NULL,
    credit_hours  SMALLINT NOT NULL CHECK (credit_hours BETWEEN 1 AND 6)
);

CREATE TABLE semesters (
    semester_id INT IDENTITY(1,1) PRIMARY KEY,
    name        NVARCHAR(50) NOT NULL UNIQUE,
    start_date  DATE NOT NULL,
    end_date    DATE NOT NULL,
    CONSTRAINT ck_semesters_dates CHECK (end_date > start_date)
);

CREATE TABLE classes (
    class_id     INT IDENTITY(1,1) PRIMARY KEY,
    course_id    INT NOT NULL REFERENCES courses(course_id),
    semester_id  INT NOT NULL REFERENCES semesters(semester_id),
    professor_id INT NOT NULL REFERENCES professors(professor_id),
    section      NVARCHAR(10) NOT NULL DEFAULT 'A',
    CONSTRAINT uq_classes_section UNIQUE (course_id, semester_id, section)
);

CREATE TABLE enrollments (
    student_id  INT NOT NULL REFERENCES students(student_id) ON DELETE CASCADE,
    class_id    INT NOT NULL REFERENCES classes(class_id) ON DELETE CASCADE,
    enrolled_at DATETIMEOFFSET NOT NULL DEFAULT SYSDATETIMEOFFSET(),
    PRIMARY KEY (student_id, class_id)
);

-- ==================================================================
-- 4. Attendance (QR based)
-- The professor opens a session; the app shows qr_token as a QR code;
-- students scan it before qr_expires_at to be marked present
-- ==================================================================
CREATE TABLE lecture_sessions (
    session_id    INT IDENTITY(1,1) PRIMARY KEY,
    class_id      INT NOT NULL REFERENCES classes(class_id) ON DELETE CASCADE,
    session_date  DATE NOT NULL,
    start_time    TIME NOT NULL,
    end_time      TIME NOT NULL,
    room          NVARCHAR(30),
    qr_token      UNIQUEIDENTIFIER NOT NULL UNIQUE DEFAULT NEWID(),
    qr_expires_at DATETIMEOFFSET NOT NULL,
    CONSTRAINT ck_sessions_time CHECK (end_time > start_time)
);

CREATE TABLE attendance (
    session_id  INT NOT NULL REFERENCES lecture_sessions(session_id) ON DELETE CASCADE,
    student_id  INT NOT NULL REFERENCES students(student_id) ON DELETE CASCADE,
    status      NVARCHAR(10) NOT NULL DEFAULT 'present'
                CHECK (status IN ('present', 'late', 'absent', 'excused')),
    recorded_at DATETIMEOFFSET NOT NULL DEFAULT SYSDATETIMEOFFSET(),
    PRIMARY KEY (session_id, student_id)
);

-- ==================================================================
-- 5. Announcements
-- Target audience is optional: NULL faculty means the whole university
-- ==================================================================
CREATE TABLE announcements (
    announcement_id INT IDENTITY(1,1) PRIMARY KEY,
    author_id       INT NOT NULL REFERENCES users(user_id),
    faculty_id      INT REFERENCES faculties(faculty_id),
    title           NVARCHAR(200) NOT NULL,
    body            NVARCHAR(MAX) NOT NULL,
    image_url       NVARCHAR(500),
    is_pinned       BIT NOT NULL DEFAULT 0,
    published_at    DATETIMEOFFSET NOT NULL DEFAULT SYSDATETIMEOFFSET(),
    expires_at      DATETIMEOFFSET,
    updated_at      DATETIMEOFFSET NOT NULL DEFAULT SYSDATETIMEOFFSET()
);

-- ==================================================================
-- 6. Restaurant ordering
-- ==================================================================
CREATE TABLE restaurants (
    restaurant_id INT IDENTITY(1,1) PRIMARY KEY,
    manager_id    INT REFERENCES users(user_id),
    name          NVARCHAR(100) NOT NULL UNIQUE,
    location      NVARCHAR(150),
    opens_at      TIME,
    closes_at     TIME,
    is_open       BIT NOT NULL DEFAULT 1
);

CREATE TABLE menu_items (
    item_id       INT IDENTITY(1,1) PRIMARY KEY,
    restaurant_id INT NOT NULL REFERENCES restaurants(restaurant_id) ON DELETE CASCADE,
    name          NVARCHAR(100) NOT NULL,
    category      NVARCHAR(50)  NOT NULL,
    description   NVARCHAR(MAX),
    price         DECIMAL(8, 2) NOT NULL CHECK (price >= 0),
    image_url     NVARCHAR(500),
    is_available  BIT NOT NULL DEFAULT 1,
    CONSTRAINT uq_menu_items_name UNIQUE (restaurant_id, name)
);

CREATE TABLE orders (
    order_id      INT IDENTITY(1,1) PRIMARY KEY,
    student_id    INT NOT NULL REFERENCES students(student_id),
    restaurant_id INT NOT NULL REFERENCES restaurants(restaurant_id),
    status        NVARCHAR(15) NOT NULL DEFAULT 'pending'
                  CHECK (status IN ('pending', 'preparing', 'ready', 'picked_up', 'cancelled')),
    total_amount  DECIMAL(10, 2) NOT NULL DEFAULT 0,
    pickup_code   UNIQUEIDENTIFIER NOT NULL UNIQUE DEFAULT NEWID(),
    created_at    DATETIMEOFFSET NOT NULL DEFAULT SYSDATETIMEOFFSET(),
    updated_at    DATETIMEOFFSET NOT NULL DEFAULT SYSDATETIMEOFFSET()
);

-- unit_price is copied at order time so later menu price changes do not alter old orders
CREATE TABLE order_items (
    order_id   INT NOT NULL REFERENCES orders(order_id) ON DELETE CASCADE,
    item_id    INT NOT NULL REFERENCES menu_items(item_id),
    quantity   SMALLINT NOT NULL CHECK (quantity > 0),
    unit_price DECIMAL(8, 2) NOT NULL CHECK (unit_price >= 0),
    PRIMARY KEY (order_id, item_id)
);

-- ==================================================================
-- 7. Trips booking
-- ==================================================================
CREATE TABLE trips (
    trip_id        INT IDENTITY(1,1) PRIMARY KEY,
    created_by     INT NOT NULL REFERENCES users(user_id),
    title          NVARCHAR(150) NOT NULL,
    destination    NVARCHAR(150) NOT NULL,
    description    NVARCHAR(MAX),
    departure_time DATETIMEOFFSET NOT NULL,
    return_time    DATETIMEOFFSET NOT NULL,
    meeting_point  NVARCHAR(150),
    price          DECIMAL(8, 2) NOT NULL DEFAULT 0 CHECK (price >= 0),
    capacity       SMALLINT NOT NULL CHECK (capacity > 0),
    status         NVARCHAR(15) NOT NULL DEFAULT 'open'
                   CHECK (status IN ('open', 'closed', 'cancelled', 'completed')),
    CONSTRAINT ck_trips_time CHECK (return_time > departure_time)
);

CREATE TABLE trip_bookings (
    booking_id INT IDENTITY(1,1) PRIMARY KEY,
    trip_id    INT NOT NULL REFERENCES trips(trip_id) ON DELETE CASCADE,
    student_id INT NOT NULL REFERENCES students(student_id) ON DELETE CASCADE,
    seats      SMALLINT NOT NULL DEFAULT 1 CHECK (seats BETWEEN 1 AND 5),
    status     NVARCHAR(15) NOT NULL DEFAULT 'confirmed'
               CHECK (status IN ('confirmed', 'cancelled', 'attended')),
    booked_at  DATETIMEOFFSET NOT NULL DEFAULT SYSDATETIMEOFFSET(),
    CONSTRAINT uq_trip_bookings UNIQUE (trip_id, student_id)
);

-- ==================================================================
-- 8. Fees and payments
-- A fee is what the student owes; payments can be partial
-- ==================================================================
CREATE TABLE fee_types (
    fee_type_id INT IDENTITY(1,1) PRIMARY KEY,
    name        NVARCHAR(100) NOT NULL UNIQUE
);

CREATE TABLE student_fees (
    fee_id      INT IDENTITY(1,1) PRIMARY KEY,
    student_id  INT NOT NULL REFERENCES students(student_id) ON DELETE CASCADE,
    fee_type_id INT NOT NULL REFERENCES fee_types(fee_type_id),
    semester_id INT REFERENCES semesters(semester_id),
    amount      DECIMAL(10, 2) NOT NULL CHECK (amount > 0),
    due_date    DATE NOT NULL,
    created_at  DATETIMEOFFSET NOT NULL DEFAULT SYSDATETIMEOFFSET(),
    CONSTRAINT uq_student_fees UNIQUE (student_id, fee_type_id, semester_id)
);

CREATE TABLE payments (
    payment_id      INT IDENTITY(1,1) PRIMARY KEY,
    fee_id          INT NOT NULL REFERENCES student_fees(fee_id) ON DELETE CASCADE,
    amount          DECIMAL(10, 2) NOT NULL CHECK (amount > 0),
    method          NVARCHAR(20) NOT NULL
                    CHECK (method IN ('cash', 'card', 'wallet', 'bank_transfer')),
    transaction_ref NVARCHAR(100),
    paid_at         DATETIMEOFFSET NOT NULL DEFAULT SYSDATETIMEOFFSET()
);

-- SQL Server allows only one NULL in a UNIQUE constraint, so use a filtered index
CREATE UNIQUE INDEX uq_payments_transaction_ref
    ON payments(transaction_ref) WHERE transaction_ref IS NOT NULL;

-- ==================================================================
-- 9. Indexes for the most common app queries
-- ==================================================================
CREATE INDEX idx_students_department     ON students(department_id);
CREATE INDEX idx_classes_professor       ON classes(professor_id);
CREATE INDEX idx_enrollments_class       ON enrollments(class_id);
CREATE INDEX idx_sessions_class_date     ON lecture_sessions(class_id, session_date);
CREATE INDEX idx_attendance_student      ON attendance(student_id);
CREATE INDEX idx_announcements_feed      ON announcements(faculty_id, published_at DESC);
CREATE INDEX idx_orders_student          ON orders(student_id, created_at DESC);
CREATE INDEX idx_orders_restaurant_state ON orders(restaurant_id, status);
CREATE INDEX idx_trip_bookings_student   ON trip_bookings(student_id);
CREATE INDEX idx_student_fees_student    ON student_fees(student_id);
CREATE INDEX idx_payments_fee            ON payments(fee_id);
GO

-- ==================================================================
-- 10. Triggers
-- SQL Server triggers fire once per statement, using the inserted/deleted tables
-- ==================================================================
CREATE TRIGGER trg_users_updated ON users
AFTER UPDATE AS
BEGIN
    SET NOCOUNT ON;
    UPDATE u SET updated_at = SYSDATETIMEOFFSET()
    FROM users u JOIN inserted i ON i.user_id = u.user_id;
END;
GO

CREATE TRIGGER trg_announcements_updated ON announcements
AFTER UPDATE AS
BEGIN
    SET NOCOUNT ON;
    UPDATE a SET updated_at = SYSDATETIMEOFFSET()
    FROM announcements a JOIN inserted i ON i.announcement_id = a.announcement_id;
END;
GO

CREATE TRIGGER trg_orders_updated ON orders
AFTER UPDATE AS
BEGIN
    SET NOCOUNT ON;
    IF UPDATE(updated_at) RETURN;
    UPDATE o SET updated_at = SYSDATETIMEOFFSET()
    FROM orders o JOIN inserted i ON i.order_id = o.order_id;
END;
GO

-- Keep orders.total_amount in sync with its items
CREATE TRIGGER trg_order_items_total ON order_items
AFTER INSERT, UPDATE, DELETE AS
BEGIN
    SET NOCOUNT ON;
    UPDATE o
    SET total_amount = ISNULL(
        (SELECT SUM(oi.quantity * oi.unit_price) FROM order_items oi WHERE oi.order_id = o.order_id), 0)
    FROM orders o
    WHERE o.order_id IN (SELECT order_id FROM inserted UNION SELECT order_id FROM deleted);
END;
GO

-- Reject bookings that exceed trip capacity or target a trip that is not open
CREATE TRIGGER trg_trip_capacity ON trip_bookings
AFTER INSERT, UPDATE AS
BEGIN
    SET NOCOUNT ON;

    IF EXISTS (
        SELECT 1
        FROM inserted i
        JOIN trips t ON t.trip_id = i.trip_id
        WHERE i.status <> 'cancelled' AND t.status <> 'open'
    )
    BEGIN
        ROLLBACK TRANSACTION;
        THROW 50001, 'Trip is not open for booking.', 1;
    END;

    IF EXISTS (
        SELECT 1
        FROM trips t WITH (UPDLOCK)
        WHERE t.trip_id IN (SELECT trip_id FROM inserted)
          AND t.capacity < (
              SELECT ISNULL(SUM(b.seats), 0)
              FROM trip_bookings b
              WHERE b.trip_id = t.trip_id AND b.status <> 'cancelled')
    )
    BEGIN
        ROLLBACK TRANSACTION;
        THROW 50002, 'Not enough seats left on this trip.', 1;
    END;
END;
GO

-- ==================================================================
-- 11. Views the API can read directly
-- ==================================================================

-- Attendance percentage per student per class
CREATE VIEW v_student_attendance AS
SELECT
    e.student_id,
    e.class_id,
    c.code AS course_code,
    c.name AS course_name,
    COUNT(ls.session_id) AS total_sessions,
    SUM(CASE WHEN a.status IN ('present', 'late') THEN 1 ELSE 0 END) AS attended_sessions,
    CAST(ROUND(100.0 * SUM(CASE WHEN a.status IN ('present', 'late') THEN 1 ELSE 0 END)
         / NULLIF(COUNT(ls.session_id), 0), 1) AS DECIMAL(5, 1)) AS attendance_pct
FROM enrollments e
JOIN classes cl ON cl.class_id = e.class_id
JOIN courses c  ON c.course_id = cl.course_id
LEFT JOIN lecture_sessions ls ON ls.class_id = e.class_id
LEFT JOIN attendance a ON a.session_id = ls.session_id AND a.student_id = e.student_id
GROUP BY e.student_id, e.class_id, c.code, c.name;
GO

-- Remaining seats per trip
CREATE VIEW v_trip_availability AS
SELECT
    t.trip_id,
    t.title,
    t.departure_time,
    t.capacity,
    ISNULL(SUM(CASE WHEN b.status <> 'cancelled' THEN b.seats END), 0) AS booked_seats,
    t.capacity - ISNULL(SUM(CASE WHEN b.status <> 'cancelled' THEN b.seats END), 0) AS available_seats,
    t.status
FROM trips t
LEFT JOIN trip_bookings b ON b.trip_id = t.trip_id
GROUP BY t.trip_id, t.title, t.departure_time, t.capacity, t.status;
GO

-- Payment status per fee
CREATE VIEW v_fee_status AS
SELECT
    f.fee_id,
    f.student_id,
    ft.name AS fee_type,
    f.amount,
    ISNULL(SUM(p.amount), 0) AS paid_amount,
    f.amount - ISNULL(SUM(p.amount), 0) AS remaining_amount,
    f.due_date,
    CASE
        WHEN ISNULL(SUM(p.amount), 0) >= f.amount     THEN 'paid'
        WHEN ISNULL(SUM(p.amount), 0) > 0             THEN 'partial'
        WHEN f.due_date < CAST(GETDATE() AS DATE)     THEN 'overdue'
        ELSE 'unpaid'
    END AS payment_status
FROM student_fees f
JOIN fee_types ft ON ft.fee_type_id = f.fee_type_id
LEFT JOIN payments p ON p.fee_id = f.fee_id
GROUP BY f.fee_id, f.student_id, ft.name, f.amount, f.due_date;
GO

-- ==================================================================
-- 12. Sample data for development and testing
-- password_hash values are placeholders; real hashes come from the API
-- ==================================================================
INSERT INTO faculties (name, code) VALUES
    (N'Faculty of Computers and Information', 'FCI'),
    (N'Faculty of Engineering', 'ENG');

INSERT INTO departments (faculty_id, name) VALUES
    (1, N'Computer Science'),
    (1, N'Information Systems'),
    (2, N'Electrical Engineering');

INSERT INTO users (full_name, email, password_hash, role) VALUES
    (N'System Admin',       'admin@uni.edu',     'hash_placeholder', 'admin'),
    (N'Dr. Ahmed Hassan',   'ahmed.h@uni.edu',   'hash_placeholder', 'professor'),
    (N'Mohamed Ali',        'mohamed.a@uni.edu', 'hash_placeholder', 'student'),
    (N'Sara Mahmoud',       'sara.m@uni.edu',    'hash_placeholder', 'student'),
    (N'Restaurant Manager', 'food@uni.edu',      'hash_placeholder', 'service_provider');

INSERT INTO professors (professor_id, department_id, academic_title) VALUES
    (2, 1, N'Associate Professor');

INSERT INTO students (student_id, student_code, department_id, academic_level, enrollment_year) VALUES
    (3, '20230001', 1, 3, 2023),
    (4, '20230002', 2, 3, 2023);

INSERT INTO courses (department_id, code, name, credit_hours) VALUES
    (1, 'CS301', N'Database Systems', 3),
    (1, 'CS302', N'Software Engineering', 3);

INSERT INTO semesters (name, start_date, end_date) VALUES
    (N'Fall 2026', '2026-09-20', '2027-01-15');

INSERT INTO classes (course_id, semester_id, professor_id) VALUES (1, 1, 2), (2, 1, 2);

INSERT INTO enrollments (student_id, class_id) VALUES (3, 1), (3, 2), (4, 1);

INSERT INTO lecture_sessions (class_id, session_date, start_time, end_time, room, qr_expires_at) VALUES
    (1, '2026-10-05', '09:00', '11:00', N'Hall A', '2026-10-05 09:15:00 +02:00'),
    (1, '2026-10-12', '09:00', '11:00', N'Hall A', '2026-10-12 09:15:00 +02:00');

INSERT INTO attendance (session_id, student_id, status) VALUES
    (1, 3, 'present'), (1, 4, 'present'), (2, 3, 'late');

INSERT INTO announcements (author_id, faculty_id, title, body, is_pinned) VALUES
    (1, NULL, N'Midterm Schedule Released', N'Check the exams page for your midterm timetable.', 1),
    (1, 1,    N'FCI Hackathon', N'Registration for the annual hackathon is now open.', 0);

INSERT INTO restaurants (manager_id, name, location, opens_at, closes_at) VALUES
    (5, N'Main Cafeteria', N'Building B, Ground Floor', '08:00', '18:00');

INSERT INTO menu_items (restaurant_id, name, category, price) VALUES
    (1, N'Chicken Sandwich', N'Sandwiches', 45.00),
    (1, N'Koshary', N'Main Dishes', 35.00),
    (1, N'Orange Juice', N'Drinks', 20.00);

INSERT INTO orders (student_id, restaurant_id) VALUES (3, 1);
INSERT INTO order_items (order_id, item_id, quantity, unit_price) VALUES
    (1, 1, 2, 45.00),
    (1, 3, 1, 20.00);

INSERT INTO trips (created_by, title, destination, departure_time, return_time, meeting_point, price, capacity) VALUES
    (1, N'Alexandria Day Trip', N'Alexandria',
     '2026-11-20 07:00:00 +02:00', '2026-11-20 22:00:00 +02:00', N'Main Gate', 250.00, 50);

INSERT INTO trip_bookings (trip_id, student_id, seats) VALUES (1, 3, 2), (1, 4, 1);

INSERT INTO fee_types (name) VALUES (N'Tuition'), (N'Housing'), (N'Lab Fees');

INSERT INTO student_fees (student_id, fee_type_id, semester_id, amount, due_date) VALUES
    (3, 1, 1, 12000.00, '2026-10-15'),
    (4, 1, 1, 12000.00, '2026-12-15');

INSERT INTO payments (fee_id, amount, method, transaction_ref) VALUES
    (1, 6000.00, 'card', 'TXN-0001');
GO

-- Quick check
SELECT * FROM v_student_attendance;
SELECT * FROM v_trip_availability;
SELECT * FROM v_fee_status;
SELECT order_id, total_amount FROM orders;