-- =====================================================================
-- univ_dbs : passwords + demo account used by the Flutter app
-- Run once in SSMS (safe to run again: every insert checks first).
--
-- Passwords are stored as SHA-256 hex (uppercase) of the plain password.
-- The API (backend/main.py) hashes the typed password the same way.
--
-- Accounts after running this script (password for all = 123456):
--   mohamed.aal@stu.dmu.edu.eg  student   (demo account button in the app)
--   mohamed.a@uni.edu           student
--   sara.m@uni.edu              student
--   ahmed.h@uni.edu             professor
--   admin@uni.edu               admin
--   food@uni.edu                service_provider
-- =====================================================================
USE [univ_dbs];
GO
SET NOCOUNT ON;
SET XACT_ABORT ON;
BEGIN TRANSACTION;

-- 1) Real passwords instead of 'hash_placeholder'
UPDATE users
SET password_hash = CONVERT(nvarchar(64), HASHBYTES('SHA2_256', '123456'), 2)
WHERE password_hash = 'hash_placeholder';

-- 2) The account the Flutter login screen fills in
IF NOT EXISTS (SELECT 1 FROM users WHERE email = 'mohamed.aal@stu.dmu.edu.eg')
BEGIN
    INSERT INTO users (full_name, email, phone, password_hash, role)
    VALUES (N'محمد عبد العال', 'mohamed.aal@stu.dmu.edu.eg', '01000000000',
            CONVERT(nvarchar(64), HASHBYTES('SHA2_256', '123456'), 2), 'student');
END;

DECLARE @uid int = (SELECT user_id FROM users WHERE email = 'mohamed.aal@stu.dmu.edu.eg');

IF NOT EXISTS (SELECT 1 FROM students WHERE student_id = @uid)
    INSERT INTO students (student_id, student_code, department_id, academic_level, enrollment_year)
    VALUES (@uid, '20241050', 1, 3, 2024);

-- Enroll in both CS classes
INSERT INTO enrollments (student_id, class_id)
SELECT @uid, c.class_id FROM classes c
WHERE c.class_id IN (1, 2)
  AND NOT EXISTS (SELECT 1 FROM enrollments e WHERE e.student_id = @uid AND e.class_id = c.class_id);

-- Fees for Fall 2026
IF NOT EXISTS (SELECT 1 FROM student_fees WHERE student_id = @uid AND fee_type_id = 1 AND semester_id = 1)
    INSERT INTO student_fees (student_id, fee_type_id, semester_id, amount, due_date)
    VALUES (@uid, 1, 1, 12000.00, '2027-01-10');
IF NOT EXISTS (SELECT 1 FROM student_fees WHERE student_id = @uid AND fee_type_id = 3 AND semester_id = 1)
    INSERT INTO student_fees (student_id, fee_type_id, semester_id, amount, due_date)
    VALUES (@uid, 3, 1, 500.00, '2027-01-10');

-- 3) A lecture session whose QR is still valid (for the attendance demo)
--    QR token to scan / type: 11111111-2222-3333-4444-555555555555
IF NOT EXISTS (SELECT 1 FROM lecture_sessions WHERE qr_token = '11111111-2222-3333-4444-555555555555')
    INSERT INTO lecture_sessions (class_id, session_date, start_time, end_time, room, qr_token, qr_expires_at)
    VALUES (1, '2026-12-23', '09:00', '11:00', N'Hall A',
            '11111111-2222-3333-4444-555555555555', '2027-01-15T23:59:00+02:00');

-- 3b) Past lectures on other weekdays so the weekly schedule has content
--     (their QR codes are already expired)
IF NOT EXISTS (SELECT 1 FROM lecture_sessions WHERE class_id = 2 AND session_date = '2026-12-20')
    INSERT INTO lecture_sessions (class_id, session_date, start_time, end_time, room, qr_expires_at)
    VALUES (2, '2026-12-20', '11:00', '13:00', N'Hall B', '2026-12-20T11:15:00+02:00');
IF NOT EXISTS (SELECT 1 FROM lecture_sessions WHERE class_id = 2 AND session_date = '2026-12-17')
    INSERT INTO lecture_sessions (class_id, session_date, start_time, end_time, room, qr_expires_at)
    VALUES (2, '2026-12-17', '10:00', '12:00', N'Lab 2', '2026-12-17T10:15:00+02:00');
IF NOT EXISTS (SELECT 1 FROM lecture_sessions WHERE class_id = 1 AND session_date = '2026-12-15')
    INSERT INTO lecture_sessions (class_id, session_date, start_time, end_time, room, qr_expires_at)
    VALUES (1, '2026-12-15', '12:00', '14:00', N'Lab 1', '2026-12-15T12:15:00+02:00');

-- 4) A second trip so the trips screen has more than one row
IF NOT EXISTS (SELECT 1 FROM trips WHERE title = N'Luxor & Aswan Trip')
    INSERT INTO trips (created_by, title, destination, description, departure_time, return_time,
                       meeting_point, price, capacity, status)
    VALUES (1, N'Luxor & Aswan Trip', N'Luxor', N'3-day cultural trip',
            '2027-02-05T06:00:00+02:00', '2027-02-08T22:00:00+02:00', N'Main Gate', 1500.00, 40, 'open');

COMMIT TRANSACTION;

SELECT user_id, full_name, email, role, LEFT(password_hash, 12) + '...' AS password_hash
FROM users ORDER BY user_id;
GO
