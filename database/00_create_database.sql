/* =====================================================================
   univ_dbs - full database creation script (SQL Server)
   University Services App - Damanhour University, FCI

   Creates: 21 tables, 3 views, 5 triggers, indexes, constraints
            and the base data (faculties, departments, users, courses ...).

   Run order:
     1) this file            -> creates univ_dbs with tables and base data
     2) 01_users_passwords_and_demo_data.sql
                             -> real passwords (123456) + demo data

   Exported from SSMS; the database file paths and server-specific
   settings were removed so it runs on any SQL Server Express.
   The 5 triggers (missing from the SSMS export) were added at the end.
   ===================================================================== */

USE [master]
GO
IF DB_ID(N'univ_dbs') IS NOT NULL
BEGIN
    RAISERROR(N'univ_dbs already exists - this script is for a fresh install. Drop it first if you want to recreate it.', 16, 1);
    SET NOEXEC ON;
END
GO
CREATE DATABASE [univ_dbs]
GO
USE [univ_dbs]
GO
/****** Object:  Table [dbo].[enrollments]    Script Date: 12/22/2026 4:32:42 AM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE TABLE [dbo].[enrollments](
	[student_id] [int] NOT NULL,
	[class_id] [int] NOT NULL,
	[enrolled_at] [datetimeoffset](7) NOT NULL,
PRIMARY KEY CLUSTERED 
(
	[student_id] ASC,
	[class_id] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
) ON [PRIMARY]
GO
/****** Object:  Table [dbo].[lecture_sessions]    Script Date: 12/22/2026 4:32:42 AM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE TABLE [dbo].[lecture_sessions](
	[session_id] [int] IDENTITY(1,1) NOT NULL,
	[class_id] [int] NOT NULL,
	[session_date] [date] NOT NULL,
	[start_time] [time](7) NOT NULL,
	[end_time] [time](7) NOT NULL,
	[room] [nvarchar](30) NULL,
	[qr_token] [uniqueidentifier] NOT NULL,
	[qr_expires_at] [datetimeoffset](7) NOT NULL,
PRIMARY KEY CLUSTERED 
(
	[session_id] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
) ON [PRIMARY]
GO
/****** Object:  Table [dbo].[attendance]    Script Date: 12/22/2026 4:32:42 AM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE TABLE [dbo].[attendance](
	[session_id] [int] NOT NULL,
	[student_id] [int] NOT NULL,
	[status] [nvarchar](10) NOT NULL,
	[recorded_at] [datetimeoffset](7) NOT NULL,
PRIMARY KEY CLUSTERED 
(
	[session_id] ASC,
	[student_id] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
) ON [PRIMARY]
GO
/****** Object:  Table [dbo].[courses]    Script Date: 12/22/2026 4:32:42 AM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE TABLE [dbo].[courses](
	[course_id] [int] IDENTITY(1,1) NOT NULL,
	[department_id] [int] NOT NULL,
	[code] [nvarchar](20) NOT NULL,
	[name] [nvarchar](150) NOT NULL,
	[credit_hours] [smallint] NOT NULL,
PRIMARY KEY CLUSTERED 
(
	[course_id] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
) ON [PRIMARY]
GO
/****** Object:  Table [dbo].[classes]    Script Date: 12/22/2026 4:32:42 AM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE TABLE [dbo].[classes](
	[class_id] [int] IDENTITY(1,1) NOT NULL,
	[course_id] [int] NOT NULL,
	[semester_id] [int] NOT NULL,
	[professor_id] [int] NOT NULL,
	[section] [nvarchar](10) NOT NULL,
PRIMARY KEY CLUSTERED 
(
	[class_id] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
) ON [PRIMARY]
GO
/****** Object:  View [dbo].[v_student_attendance]    Script Date: 12/22/2026 4:32:42 AM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

-- ==================================================================
-- 11. Views the API can read directly
-- ==================================================================

-- Attendance percentage per student per class
CREATE VIEW [dbo].[v_student_attendance] AS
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
/****** Object:  Table [dbo].[trips]    Script Date: 12/22/2026 4:32:42 AM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE TABLE [dbo].[trips](
	[trip_id] [int] IDENTITY(1,1) NOT NULL,
	[created_by] [int] NOT NULL,
	[title] [nvarchar](150) NOT NULL,
	[destination] [nvarchar](150) NOT NULL,
	[description] [nvarchar](max) NULL,
	[departure_time] [datetimeoffset](7) NOT NULL,
	[return_time] [datetimeoffset](7) NOT NULL,
	[meeting_point] [nvarchar](150) NULL,
	[price] [decimal](8, 2) NOT NULL,
	[capacity] [smallint] NOT NULL,
	[status] [nvarchar](15) NOT NULL,
PRIMARY KEY CLUSTERED 
(
	[trip_id] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
) ON [PRIMARY] TEXTIMAGE_ON [PRIMARY]
GO
/****** Object:  Table [dbo].[trip_bookings]    Script Date: 12/22/2026 4:32:42 AM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE TABLE [dbo].[trip_bookings](
	[booking_id] [int] IDENTITY(1,1) NOT NULL,
	[trip_id] [int] NOT NULL,
	[student_id] [int] NOT NULL,
	[seats] [smallint] NOT NULL,
	[status] [nvarchar](15) NOT NULL,
	[booked_at] [datetimeoffset](7) NOT NULL,
PRIMARY KEY CLUSTERED 
(
	[booking_id] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
) ON [PRIMARY]
GO
/****** Object:  View [dbo].[v_trip_availability]    Script Date: 12/22/2026 4:32:42 AM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

-- Remaining seats per trip
CREATE VIEW [dbo].[v_trip_availability] AS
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
/****** Object:  Table [dbo].[fee_types]    Script Date: 12/22/2026 4:32:42 AM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE TABLE [dbo].[fee_types](
	[fee_type_id] [int] IDENTITY(1,1) NOT NULL,
	[name] [nvarchar](100) NOT NULL,
PRIMARY KEY CLUSTERED 
(
	[fee_type_id] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
) ON [PRIMARY]
GO
/****** Object:  Table [dbo].[student_fees]    Script Date: 12/22/2026 4:32:42 AM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE TABLE [dbo].[student_fees](
	[fee_id] [int] IDENTITY(1,1) NOT NULL,
	[student_id] [int] NOT NULL,
	[fee_type_id] [int] NOT NULL,
	[semester_id] [int] NULL,
	[amount] [decimal](10, 2) NOT NULL,
	[due_date] [date] NOT NULL,
	[created_at] [datetimeoffset](7) NOT NULL,
PRIMARY KEY CLUSTERED 
(
	[fee_id] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
) ON [PRIMARY]
GO
/****** Object:  Table [dbo].[payments]    Script Date: 12/22/2026 4:32:42 AM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE TABLE [dbo].[payments](
	[payment_id] [int] IDENTITY(1,1) NOT NULL,
	[fee_id] [int] NOT NULL,
	[amount] [decimal](10, 2) NOT NULL,
	[method] [nvarchar](20) NOT NULL,
	[transaction_ref] [nvarchar](100) NULL,
	[paid_at] [datetimeoffset](7) NOT NULL,
PRIMARY KEY CLUSTERED 
(
	[payment_id] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
) ON [PRIMARY]
GO
/****** Object:  View [dbo].[v_fee_status]    Script Date: 12/22/2026 4:32:42 AM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

-- Payment status per fee
CREATE VIEW [dbo].[v_fee_status] AS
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
/****** Object:  Table [dbo].[announcements]    Script Date: 12/22/2026 4:32:42 AM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE TABLE [dbo].[announcements](
	[announcement_id] [int] IDENTITY(1,1) NOT NULL,
	[author_id] [int] NOT NULL,
	[faculty_id] [int] NULL,
	[title] [nvarchar](200) NOT NULL,
	[body] [nvarchar](max) NOT NULL,
	[image_url] [nvarchar](500) NULL,
	[is_pinned] [bit] NOT NULL,
	[published_at] [datetimeoffset](7) NOT NULL,
	[expires_at] [datetimeoffset](7) NULL,
	[updated_at] [datetimeoffset](7) NOT NULL,
PRIMARY KEY CLUSTERED 
(
	[announcement_id] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
) ON [PRIMARY] TEXTIMAGE_ON [PRIMARY]
GO
/****** Object:  Table [dbo].[departments]    Script Date: 12/22/2026 4:32:42 AM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE TABLE [dbo].[departments](
	[department_id] [int] IDENTITY(1,1) NOT NULL,
	[faculty_id] [int] NOT NULL,
	[name] [nvarchar](150) NOT NULL,
PRIMARY KEY CLUSTERED 
(
	[department_id] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
) ON [PRIMARY]
GO
/****** Object:  Table [dbo].[faculties]    Script Date: 12/22/2026 4:32:42 AM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE TABLE [dbo].[faculties](
	[faculty_id] [int] IDENTITY(1,1) NOT NULL,
	[name] [nvarchar](150) NOT NULL,
	[code] [nvarchar](10) NOT NULL,
PRIMARY KEY CLUSTERED 
(
	[faculty_id] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
) ON [PRIMARY]
GO
/****** Object:  Table [dbo].[menu_items]    Script Date: 12/22/2026 4:32:42 AM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE TABLE [dbo].[menu_items](
	[item_id] [int] IDENTITY(1,1) NOT NULL,
	[restaurant_id] [int] NOT NULL,
	[name] [nvarchar](100) NOT NULL,
	[category] [nvarchar](50) NOT NULL,
	[description] [nvarchar](max) NULL,
	[price] [decimal](8, 2) NOT NULL,
	[image_url] [nvarchar](500) NULL,
	[is_available] [bit] NOT NULL,
PRIMARY KEY CLUSTERED 
(
	[item_id] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
) ON [PRIMARY] TEXTIMAGE_ON [PRIMARY]
GO
/****** Object:  Table [dbo].[order_items]    Script Date: 12/22/2026 4:32:42 AM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE TABLE [dbo].[order_items](
	[order_id] [int] NOT NULL,
	[item_id] [int] NOT NULL,
	[quantity] [smallint] NOT NULL,
	[unit_price] [decimal](8, 2) NOT NULL,
PRIMARY KEY CLUSTERED 
(
	[order_id] ASC,
	[item_id] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
) ON [PRIMARY]
GO
/****** Object:  Table [dbo].[orders]    Script Date: 12/22/2026 4:32:42 AM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE TABLE [dbo].[orders](
	[order_id] [int] IDENTITY(1,1) NOT NULL,
	[student_id] [int] NOT NULL,
	[restaurant_id] [int] NOT NULL,
	[status] [nvarchar](15) NOT NULL,
	[total_amount] [decimal](10, 2) NOT NULL,
	[pickup_code] [uniqueidentifier] NOT NULL,
	[created_at] [datetimeoffset](7) NOT NULL,
	[updated_at] [datetimeoffset](7) NOT NULL,
PRIMARY KEY CLUSTERED 
(
	[order_id] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
) ON [PRIMARY]
GO
/****** Object:  Table [dbo].[professors]    Script Date: 12/22/2026 4:32:42 AM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE TABLE [dbo].[professors](
	[professor_id] [int] NOT NULL,
	[department_id] [int] NOT NULL,
	[academic_title] [nvarchar](50) NULL,
PRIMARY KEY CLUSTERED 
(
	[professor_id] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
) ON [PRIMARY]
GO
/****** Object:  Table [dbo].[restaurants]    Script Date: 12/22/2026 4:32:42 AM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE TABLE [dbo].[restaurants](
	[restaurant_id] [int] IDENTITY(1,1) NOT NULL,
	[manager_id] [int] NULL,
	[name] [nvarchar](100) NOT NULL,
	[location] [nvarchar](150) NULL,
	[opens_at] [time](7) NULL,
	[closes_at] [time](7) NULL,
	[is_open] [bit] NOT NULL,
PRIMARY KEY CLUSTERED 
(
	[restaurant_id] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
) ON [PRIMARY]
GO
/****** Object:  Table [dbo].[semesters]    Script Date: 12/22/2026 4:32:42 AM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE TABLE [dbo].[semesters](
	[semester_id] [int] IDENTITY(1,1) NOT NULL,
	[name] [nvarchar](50) NOT NULL,
	[start_date] [date] NOT NULL,
	[end_date] [date] NOT NULL,
PRIMARY KEY CLUSTERED 
(
	[semester_id] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
) ON [PRIMARY]
GO
/****** Object:  Table [dbo].[students]    Script Date: 12/22/2026 4:32:42 AM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE TABLE [dbo].[students](
	[student_id] [int] NOT NULL,
	[student_code] [nvarchar](20) NOT NULL,
	[department_id] [int] NOT NULL,
	[academic_level] [smallint] NOT NULL,
	[enrollment_year] [smallint] NOT NULL,
PRIMARY KEY CLUSTERED 
(
	[student_id] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
) ON [PRIMARY]
GO
/****** Object:  Table [dbo].[users]    Script Date: 12/22/2026 4:32:42 AM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE TABLE [dbo].[users](
	[user_id] [int] IDENTITY(1,1) NOT NULL,
	[full_name] [nvarchar](150) NOT NULL,
	[email] [nvarchar](150) NOT NULL,
	[phone] [nvarchar](20) NULL,
	[password_hash] [nvarchar](255) NOT NULL,
	[role] [nvarchar](20) NOT NULL,
	[is_active] [bit] NOT NULL,
	[created_at] [datetimeoffset](7) NOT NULL,
	[updated_at] [datetimeoffset](7) NOT NULL,
PRIMARY KEY CLUSTERED 
(
	[user_id] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
) ON [PRIMARY]
GO
SET IDENTITY_INSERT [dbo].[announcements] ON 
GO
INSERT [dbo].[announcements] ([announcement_id], [author_id], [faculty_id], [title], [body], [image_url], [is_pinned], [published_at], [expires_at], [updated_at]) VALUES (1, 1, NULL, N'Midterm Schedule Released', N'Check the exams page for your midterm timetable.', NULL, 1, CAST(N'2026-11-03T00:55:19.9390638+02:00' AS DateTimeOffset), NULL, CAST(N'2026-11-03T00:55:19.9390638+02:00' AS DateTimeOffset))
GO
INSERT [dbo].[announcements] ([announcement_id], [author_id], [faculty_id], [title], [body], [image_url], [is_pinned], [published_at], [expires_at], [updated_at]) VALUES (2, 1, 1, N'FCI Hackathon', N'Registration for the annual hackathon is now open.', NULL, 0, CAST(N'2026-11-03T00:55:19.9390638+02:00' AS DateTimeOffset), NULL, CAST(N'2026-11-03T00:55:19.9390638+02:00' AS DateTimeOffset))
GO
SET IDENTITY_INSERT [dbo].[announcements] OFF
GO
INSERT [dbo].[attendance] ([session_id], [student_id], [status], [recorded_at]) VALUES (1, 3, N'present', CAST(N'2026-11-03T00:55:19.9380400+02:00' AS DateTimeOffset))
GO
INSERT [dbo].[attendance] ([session_id], [student_id], [status], [recorded_at]) VALUES (1, 4, N'present', CAST(N'2026-11-03T00:55:19.9380400+02:00' AS DateTimeOffset))
GO
INSERT [dbo].[attendance] ([session_id], [student_id], [status], [recorded_at]) VALUES (2, 3, N'late', CAST(N'2026-11-03T00:55:19.9380400+02:00' AS DateTimeOffset))
GO
SET IDENTITY_INSERT [dbo].[classes] ON 
GO
INSERT [dbo].[classes] ([class_id], [course_id], [semester_id], [professor_id], [section]) VALUES (1, 1, 1, 2, N'A')
GO
INSERT [dbo].[classes] ([class_id], [course_id], [semester_id], [professor_id], [section]) VALUES (2, 2, 1, 2, N'A')
GO
SET IDENTITY_INSERT [dbo].[classes] OFF
GO
SET IDENTITY_INSERT [dbo].[courses] ON 
GO
INSERT [dbo].[courses] ([course_id], [department_id], [code], [name], [credit_hours]) VALUES (1, 1, N'CS301', N'Database Systems', 3)
GO
INSERT [dbo].[courses] ([course_id], [department_id], [code], [name], [credit_hours]) VALUES (2, 1, N'CS302', N'Software Engineering', 3)
GO
SET IDENTITY_INSERT [dbo].[courses] OFF
GO
SET IDENTITY_INSERT [dbo].[departments] ON 
GO
INSERT [dbo].[departments] ([department_id], [faculty_id], [name]) VALUES (1, 1, N'Computer Science')
GO
INSERT [dbo].[departments] ([department_id], [faculty_id], [name]) VALUES (2, 1, N'Information Systems')
GO
INSERT [dbo].[departments] ([department_id], [faculty_id], [name]) VALUES (3, 2, N'Electrical Engineering')
GO
SET IDENTITY_INSERT [dbo].[departments] OFF
GO
INSERT [dbo].[enrollments] ([student_id], [class_id], [enrolled_at]) VALUES (3, 1, CAST(N'2026-11-03T00:55:19.9367615+02:00' AS DateTimeOffset))
GO
INSERT [dbo].[enrollments] ([student_id], [class_id], [enrolled_at]) VALUES (3, 2, CAST(N'2026-11-03T00:55:19.9367615+02:00' AS DateTimeOffset))
GO
INSERT [dbo].[enrollments] ([student_id], [class_id], [enrolled_at]) VALUES (4, 1, CAST(N'2026-11-03T00:55:19.9367615+02:00' AS DateTimeOffset))
GO
SET IDENTITY_INSERT [dbo].[faculties] ON 
GO
INSERT [dbo].[faculties] ([faculty_id], [name], [code]) VALUES (1, N'Faculty of Computers and Information', N'FCI')
GO
INSERT [dbo].[faculties] ([faculty_id], [name], [code]) VALUES (2, N'Faculty of Engineering', N'ENG')
GO
SET IDENTITY_INSERT [dbo].[faculties] OFF
GO
SET IDENTITY_INSERT [dbo].[fee_types] ON 
GO
INSERT [dbo].[fee_types] ([fee_type_id], [name]) VALUES (2, N'Housing')
GO
INSERT [dbo].[fee_types] ([fee_type_id], [name]) VALUES (3, N'Lab Fees')
GO
INSERT [dbo].[fee_types] ([fee_type_id], [name]) VALUES (1, N'Tuition')
GO
SET IDENTITY_INSERT [dbo].[fee_types] OFF
GO
SET IDENTITY_INSERT [dbo].[lecture_sessions] ON 
GO
INSERT [dbo].[lecture_sessions] ([session_id], [class_id], [session_date], [start_time], [end_time], [room], [qr_token], [qr_expires_at]) VALUES (1, 1, CAST(N'2026-10-05' AS Date), CAST(N'09:00:00' AS Time), CAST(N'11:00:00' AS Time), N'Hall A', N'af68a290-4316-44da-8872-45f6e8b8706d', CAST(N'2026-10-05T09:15:00.0000000+02:00' AS DateTimeOffset))
GO
INSERT [dbo].[lecture_sessions] ([session_id], [class_id], [session_date], [start_time], [end_time], [room], [qr_token], [qr_expires_at]) VALUES (2, 1, CAST(N'2026-10-12' AS Date), CAST(N'09:00:00' AS Time), CAST(N'11:00:00' AS Time), N'Hall A', N'31a307fe-8fba-423a-92e8-b3b3ce5b9d5a', CAST(N'2026-10-12T09:15:00.0000000+02:00' AS DateTimeOffset))
GO
SET IDENTITY_INSERT [dbo].[lecture_sessions] OFF
GO
SET IDENTITY_INSERT [dbo].[menu_items] ON 
GO
INSERT [dbo].[menu_items] ([item_id], [restaurant_id], [name], [category], [description], [price], [image_url], [is_available]) VALUES (1, 1, N'Chicken Sandwich', N'Sandwiches', NULL, CAST(45.00 AS Decimal(8, 2)), NULL, 1)
GO
INSERT [dbo].[menu_items] ([item_id], [restaurant_id], [name], [category], [description], [price], [image_url], [is_available]) VALUES (2, 1, N'Koshary', N'Main Dishes', NULL, CAST(35.00 AS Decimal(8, 2)), NULL, 1)
GO
INSERT [dbo].[menu_items] ([item_id], [restaurant_id], [name], [category], [description], [price], [image_url], [is_available]) VALUES (3, 1, N'Orange Juice', N'Drinks', NULL, CAST(20.00 AS Decimal(8, 2)), NULL, 1)
GO
SET IDENTITY_INSERT [dbo].[menu_items] OFF
GO
INSERT [dbo].[order_items] ([order_id], [item_id], [quantity], [unit_price]) VALUES (1, 1, 2, CAST(45.00 AS Decimal(8, 2)))
GO
INSERT [dbo].[order_items] ([order_id], [item_id], [quantity], [unit_price]) VALUES (1, 3, 1, CAST(20.00 AS Decimal(8, 2)))
GO
SET IDENTITY_INSERT [dbo].[orders] ON 
GO
INSERT [dbo].[orders] ([order_id], [student_id], [restaurant_id], [status], [total_amount], [pickup_code], [created_at], [updated_at]) VALUES (1, 3, 1, N'pending', CAST(110.00 AS Decimal(10, 2)), N'f237dda4-ff6a-475e-85f4-abe002121a1d', CAST(N'2026-11-03T00:55:19.9430344+02:00' AS DateTimeOffset), CAST(N'2026-11-03T00:55:19.9918206+02:00' AS DateTimeOffset))
GO
SET IDENTITY_INSERT [dbo].[orders] OFF
GO
SET IDENTITY_INSERT [dbo].[payments] ON 
GO
INSERT [dbo].[payments] ([payment_id], [fee_id], [amount], [method], [transaction_ref], [paid_at]) VALUES (1, 1, CAST(6000.00 AS Decimal(10, 2)), N'card', N'TXN-0001', CAST(N'2026-11-03T00:55:20.0380901+02:00' AS DateTimeOffset))
GO
SET IDENTITY_INSERT [dbo].[payments] OFF
GO
INSERT [dbo].[professors] ([professor_id], [department_id], [academic_title]) VALUES (2, 1, N'Associate Professor')
GO
SET IDENTITY_INSERT [dbo].[restaurants] ON 
GO
INSERT [dbo].[restaurants] ([restaurant_id], [manager_id], [name], [location], [opens_at], [closes_at], [is_open]) VALUES (1, 5, N'Main Cafeteria', N'Building B, Ground Floor', CAST(N'08:00:00' AS Time), CAST(N'18:00:00' AS Time), 1)
GO
SET IDENTITY_INSERT [dbo].[restaurants] OFF
GO
SET IDENTITY_INSERT [dbo].[semesters] ON 
GO
INSERT [dbo].[semesters] ([semester_id], [name], [start_date], [end_date]) VALUES (1, N'Fall 2026', CAST(N'2026-09-20' AS Date), CAST(N'2027-01-15' AS Date))
GO
SET IDENTITY_INSERT [dbo].[semesters] OFF
GO
SET IDENTITY_INSERT [dbo].[student_fees] ON 
GO
INSERT [dbo].[student_fees] ([fee_id], [student_id], [fee_type_id], [semester_id], [amount], [due_date], [created_at]) VALUES (1, 3, 1, 1, CAST(12000.00 AS Decimal(10, 2)), CAST(N'2026-10-15' AS Date), CAST(N'2026-11-03T00:55:20.0368261+02:00' AS DateTimeOffset))
GO
INSERT [dbo].[student_fees] ([fee_id], [student_id], [fee_type_id], [semester_id], [amount], [due_date], [created_at]) VALUES (2, 4, 1, 1, CAST(12000.00 AS Decimal(10, 2)), CAST(N'2026-12-15' AS Date), CAST(N'2026-11-03T00:55:20.0368261+02:00' AS DateTimeOffset))
GO
SET IDENTITY_INSERT [dbo].[student_fees] OFF
GO
INSERT [dbo].[students] ([student_id], [student_code], [department_id], [academic_level], [enrollment_year]) VALUES (3, N'20230001', 1, 3, 2023)
GO
INSERT [dbo].[students] ([student_id], [student_code], [department_id], [academic_level], [enrollment_year]) VALUES (4, N'20230002', 2, 3, 2023)
GO
SET IDENTITY_INSERT [dbo].[trip_bookings] ON 
GO
INSERT [dbo].[trip_bookings] ([booking_id], [trip_id], [student_id], [seats], [status], [booked_at]) VALUES (1, 1, 3, 2, N'confirmed', CAST(N'2026-11-03T00:55:19.9951806+02:00' AS DateTimeOffset))
GO
INSERT [dbo].[trip_bookings] ([booking_id], [trip_id], [student_id], [seats], [status], [booked_at]) VALUES (2, 1, 4, 1, N'confirmed', CAST(N'2026-11-03T00:55:19.9951806+02:00' AS DateTimeOffset))
GO
SET IDENTITY_INSERT [dbo].[trip_bookings] OFF
GO
SET IDENTITY_INSERT [dbo].[trips] ON 
GO
INSERT [dbo].[trips] ([trip_id], [created_by], [title], [destination], [description], [departure_time], [return_time], [meeting_point], [price], [capacity], [status]) VALUES (1, 1, N'Alexandria Day Trip', N'Alexandria', NULL, CAST(N'2026-11-20T07:00:00.0000000+02:00' AS DateTimeOffset), CAST(N'2026-11-20T22:00:00.0000000+02:00' AS DateTimeOffset), N'Main Gate', CAST(250.00 AS Decimal(8, 2)), 50, N'open')
GO
SET IDENTITY_INSERT [dbo].[trips] OFF
GO
SET IDENTITY_INSERT [dbo].[users] ON 
GO
INSERT [dbo].[users] ([user_id], [full_name], [email], [phone], [password_hash], [role], [is_active], [created_at], [updated_at]) VALUES (1, N'System Admin', N'admin@uni.edu', NULL, N'hash_placeholder', N'admin', 1, CAST(N'2026-11-03T00:55:19.9317908+02:00' AS DateTimeOffset), CAST(N'2026-11-03T00:55:19.9317908+02:00' AS DateTimeOffset))
GO
INSERT [dbo].[users] ([user_id], [full_name], [email], [phone], [password_hash], [role], [is_active], [created_at], [updated_at]) VALUES (2, N'Dr. Ahmed Hassan', N'ahmed.h@uni.edu', NULL, N'hash_placeholder', N'professor', 1, CAST(N'2026-11-03T00:55:19.9317908+02:00' AS DateTimeOffset), CAST(N'2026-11-03T00:55:19.9317908+02:00' AS DateTimeOffset))
GO
INSERT [dbo].[users] ([user_id], [full_name], [email], [phone], [password_hash], [role], [is_active], [created_at], [updated_at]) VALUES (3, N'Mohamed Ali', N'mohamed.a@uni.edu', NULL, N'hash_placeholder', N'student', 1, CAST(N'2026-11-03T00:55:19.9317908+02:00' AS DateTimeOffset), CAST(N'2026-11-03T00:55:19.9317908+02:00' AS DateTimeOffset))
GO
INSERT [dbo].[users] ([user_id], [full_name], [email], [phone], [password_hash], [role], [is_active], [created_at], [updated_at]) VALUES (4, N'Sara Mahmoud', N'sara.m@uni.edu', NULL, N'hash_placeholder', N'student', 1, CAST(N'2026-11-03T00:55:19.9317908+02:00' AS DateTimeOffset), CAST(N'2026-11-03T00:55:19.9317908+02:00' AS DateTimeOffset))
GO
INSERT [dbo].[users] ([user_id], [full_name], [email], [phone], [password_hash], [role], [is_active], [created_at], [updated_at]) VALUES (5, N'Restaurant Manager', N'food@uni.edu', NULL, N'hash_placeholder', N'service_provider', 1, CAST(N'2026-11-03T00:55:19.9317908+02:00' AS DateTimeOffset), CAST(N'2026-11-03T00:55:19.9317908+02:00' AS DateTimeOffset))
GO
SET IDENTITY_INSERT [dbo].[users] OFF
GO
/****** Object:  Index [idx_announcements_feed]    Script Date: 12/22/2026 4:32:42 AM ******/
CREATE NONCLUSTERED INDEX [idx_announcements_feed] ON [dbo].[announcements]
(
	[faculty_id] ASC,
	[published_at] DESC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, SORT_IN_TEMPDB = OFF, DROP_EXISTING = OFF, ONLINE = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
GO
/****** Object:  Index [idx_attendance_student]    Script Date: 12/22/2026 4:32:42 AM ******/
CREATE NONCLUSTERED INDEX [idx_attendance_student] ON [dbo].[attendance]
(
	[student_id] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, SORT_IN_TEMPDB = OFF, DROP_EXISTING = OFF, ONLINE = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
GO
SET ANSI_PADDING ON
GO
/****** Object:  Index [uq_classes_section]    Script Date: 12/22/2026 4:32:42 AM ******/
ALTER TABLE [dbo].[classes] ADD  CONSTRAINT [uq_classes_section] UNIQUE NONCLUSTERED 
(
	[course_id] ASC,
	[semester_id] ASC,
	[section] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, SORT_IN_TEMPDB = OFF, IGNORE_DUP_KEY = OFF, ONLINE = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
GO
/****** Object:  Index [idx_classes_professor]    Script Date: 12/22/2026 4:32:42 AM ******/
CREATE NONCLUSTERED INDEX [idx_classes_professor] ON [dbo].[classes]
(
	[professor_id] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, SORT_IN_TEMPDB = OFF, DROP_EXISTING = OFF, ONLINE = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
GO
SET ANSI_PADDING ON
GO
/****** Object:  Index [UQ__courses__357D4CF9DF1B22E5]    Script Date: 12/22/2026 4:32:42 AM ******/
ALTER TABLE [dbo].[courses] ADD UNIQUE NONCLUSTERED 
(
	[code] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, SORT_IN_TEMPDB = OFF, IGNORE_DUP_KEY = OFF, ONLINE = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
GO
SET ANSI_PADDING ON
GO
/****** Object:  Index [uq_departments_name]    Script Date: 12/22/2026 4:32:42 AM ******/
ALTER TABLE [dbo].[departments] ADD  CONSTRAINT [uq_departments_name] UNIQUE NONCLUSTERED 
(
	[faculty_id] ASC,
	[name] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, SORT_IN_TEMPDB = OFF, IGNORE_DUP_KEY = OFF, ONLINE = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
GO
/****** Object:  Index [idx_enrollments_class]    Script Date: 12/22/2026 4:32:42 AM ******/
CREATE NONCLUSTERED INDEX [idx_enrollments_class] ON [dbo].[enrollments]
(
	[class_id] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, SORT_IN_TEMPDB = OFF, DROP_EXISTING = OFF, ONLINE = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
GO
SET ANSI_PADDING ON
GO
/****** Object:  Index [UQ__facultie__357D4CF9BA2BF2BC]    Script Date: 12/22/2026 4:32:42 AM ******/
ALTER TABLE [dbo].[faculties] ADD UNIQUE NONCLUSTERED 
(
	[code] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, SORT_IN_TEMPDB = OFF, IGNORE_DUP_KEY = OFF, ONLINE = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
GO
SET ANSI_PADDING ON
GO
/****** Object:  Index [UQ__facultie__72E12F1BA484CB73]    Script Date: 12/22/2026 4:32:42 AM ******/
ALTER TABLE [dbo].[faculties] ADD UNIQUE NONCLUSTERED 
(
	[name] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, SORT_IN_TEMPDB = OFF, IGNORE_DUP_KEY = OFF, ONLINE = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
GO
SET ANSI_PADDING ON
GO
/****** Object:  Index [UQ__fee_type__72E12F1BCD5DF1B0]    Script Date: 12/22/2026 4:32:42 AM ******/
ALTER TABLE [dbo].[fee_types] ADD UNIQUE NONCLUSTERED 
(
	[name] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, SORT_IN_TEMPDB = OFF, IGNORE_DUP_KEY = OFF, ONLINE = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
GO
/****** Object:  Index [UQ__lecture___2254D598A9052089]    Script Date: 12/22/2026 4:32:42 AM ******/
ALTER TABLE [dbo].[lecture_sessions] ADD UNIQUE NONCLUSTERED 
(
	[qr_token] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, SORT_IN_TEMPDB = OFF, IGNORE_DUP_KEY = OFF, ONLINE = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
GO
/****** Object:  Index [idx_sessions_class_date]    Script Date: 12/22/2026 4:32:42 AM ******/
CREATE NONCLUSTERED INDEX [idx_sessions_class_date] ON [dbo].[lecture_sessions]
(
	[class_id] ASC,
	[session_date] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, SORT_IN_TEMPDB = OFF, DROP_EXISTING = OFF, ONLINE = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
GO
SET ANSI_PADDING ON
GO
/****** Object:  Index [uq_menu_items_name]    Script Date: 12/22/2026 4:32:42 AM ******/
ALTER TABLE [dbo].[menu_items] ADD  CONSTRAINT [uq_menu_items_name] UNIQUE NONCLUSTERED 
(
	[restaurant_id] ASC,
	[name] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, SORT_IN_TEMPDB = OFF, IGNORE_DUP_KEY = OFF, ONLINE = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
GO
/****** Object:  Index [UQ__orders__D730DD9F6B0CCDCD]    Script Date: 12/22/2026 4:32:42 AM ******/
ALTER TABLE [dbo].[orders] ADD UNIQUE NONCLUSTERED 
(
	[pickup_code] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, SORT_IN_TEMPDB = OFF, IGNORE_DUP_KEY = OFF, ONLINE = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
GO
SET ANSI_PADDING ON
GO
/****** Object:  Index [idx_orders_restaurant_state]    Script Date: 12/22/2026 4:32:42 AM ******/
CREATE NONCLUSTERED INDEX [idx_orders_restaurant_state] ON [dbo].[orders]
(
	[restaurant_id] ASC,
	[status] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, SORT_IN_TEMPDB = OFF, DROP_EXISTING = OFF, ONLINE = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
GO
/****** Object:  Index [idx_orders_student]    Script Date: 12/22/2026 4:32:42 AM ******/
CREATE NONCLUSTERED INDEX [idx_orders_student] ON [dbo].[orders]
(
	[student_id] ASC,
	[created_at] DESC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, SORT_IN_TEMPDB = OFF, DROP_EXISTING = OFF, ONLINE = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
GO
/****** Object:  Index [idx_payments_fee]    Script Date: 12/22/2026 4:32:42 AM ******/
CREATE NONCLUSTERED INDEX [idx_payments_fee] ON [dbo].[payments]
(
	[fee_id] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, SORT_IN_TEMPDB = OFF, DROP_EXISTING = OFF, ONLINE = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
GO
SET ANSI_PADDING ON
GO
/****** Object:  Index [uq_payments_transaction_ref]    Script Date: 12/22/2026 4:32:42 AM ******/
CREATE UNIQUE NONCLUSTERED INDEX [uq_payments_transaction_ref] ON [dbo].[payments]
(
	[transaction_ref] ASC
)
WHERE ([transaction_ref] IS NOT NULL)
WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, SORT_IN_TEMPDB = OFF, IGNORE_DUP_KEY = OFF, DROP_EXISTING = OFF, ONLINE = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
GO
SET ANSI_PADDING ON
GO
/****** Object:  Index [UQ__restaura__72E12F1BADA5C648]    Script Date: 12/22/2026 4:32:42 AM ******/
ALTER TABLE [dbo].[restaurants] ADD UNIQUE NONCLUSTERED 
(
	[name] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, SORT_IN_TEMPDB = OFF, IGNORE_DUP_KEY = OFF, ONLINE = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
GO
SET ANSI_PADDING ON
GO
/****** Object:  Index [UQ__semester__72E12F1BB3AF470B]    Script Date: 12/22/2026 4:32:42 AM ******/
ALTER TABLE [dbo].[semesters] ADD UNIQUE NONCLUSTERED 
(
	[name] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, SORT_IN_TEMPDB = OFF, IGNORE_DUP_KEY = OFF, ONLINE = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
GO
/****** Object:  Index [uq_student_fees]    Script Date: 12/22/2026 4:32:42 AM ******/
ALTER TABLE [dbo].[student_fees] ADD  CONSTRAINT [uq_student_fees] UNIQUE NONCLUSTERED 
(
	[student_id] ASC,
	[fee_type_id] ASC,
	[semester_id] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, SORT_IN_TEMPDB = OFF, IGNORE_DUP_KEY = OFF, ONLINE = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
GO
/****** Object:  Index [idx_student_fees_student]    Script Date: 12/22/2026 4:32:42 AM ******/
CREATE NONCLUSTERED INDEX [idx_student_fees_student] ON [dbo].[student_fees]
(
	[student_id] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, SORT_IN_TEMPDB = OFF, DROP_EXISTING = OFF, ONLINE = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
GO
SET ANSI_PADDING ON
GO
/****** Object:  Index [UQ__students__6DF33C45F698F684]    Script Date: 12/22/2026 4:32:42 AM ******/
ALTER TABLE [dbo].[students] ADD UNIQUE NONCLUSTERED 
(
	[student_code] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, SORT_IN_TEMPDB = OFF, IGNORE_DUP_KEY = OFF, ONLINE = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
GO
/****** Object:  Index [idx_students_department]    Script Date: 12/22/2026 4:32:42 AM ******/
CREATE NONCLUSTERED INDEX [idx_students_department] ON [dbo].[students]
(
	[department_id] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, SORT_IN_TEMPDB = OFF, DROP_EXISTING = OFF, ONLINE = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
GO
/****** Object:  Index [uq_trip_bookings]    Script Date: 12/22/2026 4:32:42 AM ******/
ALTER TABLE [dbo].[trip_bookings] ADD  CONSTRAINT [uq_trip_bookings] UNIQUE NONCLUSTERED 
(
	[trip_id] ASC,
	[student_id] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, SORT_IN_TEMPDB = OFF, IGNORE_DUP_KEY = OFF, ONLINE = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
GO
/****** Object:  Index [idx_trip_bookings_student]    Script Date: 12/22/2026 4:32:42 AM ******/
CREATE NONCLUSTERED INDEX [idx_trip_bookings_student] ON [dbo].[trip_bookings]
(
	[student_id] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, SORT_IN_TEMPDB = OFF, DROP_EXISTING = OFF, ONLINE = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
GO
SET ANSI_PADDING ON
GO
/****** Object:  Index [UQ__users__AB6E61647EA8D85F]    Script Date: 12/22/2026 4:32:42 AM ******/
ALTER TABLE [dbo].[users] ADD UNIQUE NONCLUSTERED 
(
	[email] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, SORT_IN_TEMPDB = OFF, IGNORE_DUP_KEY = OFF, ONLINE = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
GO
ALTER TABLE [dbo].[announcements] ADD  DEFAULT ((0)) FOR [is_pinned]
GO
ALTER TABLE [dbo].[announcements] ADD  DEFAULT (sysdatetimeoffset()) FOR [published_at]
GO
ALTER TABLE [dbo].[announcements] ADD  DEFAULT (sysdatetimeoffset()) FOR [updated_at]
GO
ALTER TABLE [dbo].[attendance] ADD  DEFAULT ('present') FOR [status]
GO
ALTER TABLE [dbo].[attendance] ADD  DEFAULT (sysdatetimeoffset()) FOR [recorded_at]
GO
ALTER TABLE [dbo].[classes] ADD  DEFAULT ('A') FOR [section]
GO
ALTER TABLE [dbo].[enrollments] ADD  DEFAULT (sysdatetimeoffset()) FOR [enrolled_at]
GO
ALTER TABLE [dbo].[lecture_sessions] ADD  DEFAULT (newid()) FOR [qr_token]
GO
ALTER TABLE [dbo].[menu_items] ADD  DEFAULT ((1)) FOR [is_available]
GO
ALTER TABLE [dbo].[orders] ADD  DEFAULT ('pending') FOR [status]
GO
ALTER TABLE [dbo].[orders] ADD  DEFAULT ((0)) FOR [total_amount]
GO
ALTER TABLE [dbo].[orders] ADD  DEFAULT (newid()) FOR [pickup_code]
GO
ALTER TABLE [dbo].[orders] ADD  DEFAULT (sysdatetimeoffset()) FOR [created_at]
GO
ALTER TABLE [dbo].[orders] ADD  DEFAULT (sysdatetimeoffset()) FOR [updated_at]
GO
ALTER TABLE [dbo].[payments] ADD  DEFAULT (sysdatetimeoffset()) FOR [paid_at]
GO
ALTER TABLE [dbo].[restaurants] ADD  DEFAULT ((1)) FOR [is_open]
GO
ALTER TABLE [dbo].[student_fees] ADD  DEFAULT (sysdatetimeoffset()) FOR [created_at]
GO
ALTER TABLE [dbo].[trip_bookings] ADD  DEFAULT ((1)) FOR [seats]
GO
ALTER TABLE [dbo].[trip_bookings] ADD  DEFAULT ('confirmed') FOR [status]
GO
ALTER TABLE [dbo].[trip_bookings] ADD  DEFAULT (sysdatetimeoffset()) FOR [booked_at]
GO
ALTER TABLE [dbo].[trips] ADD  DEFAULT ((0)) FOR [price]
GO
ALTER TABLE [dbo].[trips] ADD  DEFAULT ('open') FOR [status]
GO
ALTER TABLE [dbo].[users] ADD  DEFAULT ((1)) FOR [is_active]
GO
ALTER TABLE [dbo].[users] ADD  DEFAULT (sysdatetimeoffset()) FOR [created_at]
GO
ALTER TABLE [dbo].[users] ADD  DEFAULT (sysdatetimeoffset()) FOR [updated_at]
GO
ALTER TABLE [dbo].[announcements]  WITH CHECK ADD FOREIGN KEY([author_id])
REFERENCES [dbo].[users] ([user_id])
GO
ALTER TABLE [dbo].[announcements]  WITH CHECK ADD FOREIGN KEY([faculty_id])
REFERENCES [dbo].[faculties] ([faculty_id])
GO
ALTER TABLE [dbo].[attendance]  WITH CHECK ADD FOREIGN KEY([session_id])
REFERENCES [dbo].[lecture_sessions] ([session_id])
ON DELETE CASCADE
GO
ALTER TABLE [dbo].[attendance]  WITH CHECK ADD FOREIGN KEY([student_id])
REFERENCES [dbo].[students] ([student_id])
ON DELETE CASCADE
GO
ALTER TABLE [dbo].[classes]  WITH CHECK ADD FOREIGN KEY([course_id])
REFERENCES [dbo].[courses] ([course_id])
GO
ALTER TABLE [dbo].[classes]  WITH CHECK ADD FOREIGN KEY([professor_id])
REFERENCES [dbo].[professors] ([professor_id])
GO
ALTER TABLE [dbo].[classes]  WITH CHECK ADD FOREIGN KEY([semester_id])
REFERENCES [dbo].[semesters] ([semester_id])
GO
ALTER TABLE [dbo].[courses]  WITH CHECK ADD FOREIGN KEY([department_id])
REFERENCES [dbo].[departments] ([department_id])
GO
ALTER TABLE [dbo].[departments]  WITH CHECK ADD FOREIGN KEY([faculty_id])
REFERENCES [dbo].[faculties] ([faculty_id])
GO
ALTER TABLE [dbo].[enrollments]  WITH CHECK ADD FOREIGN KEY([class_id])
REFERENCES [dbo].[classes] ([class_id])
ON DELETE CASCADE
GO
ALTER TABLE [dbo].[enrollments]  WITH CHECK ADD FOREIGN KEY([student_id])
REFERENCES [dbo].[students] ([student_id])
ON DELETE CASCADE
GO
ALTER TABLE [dbo].[lecture_sessions]  WITH CHECK ADD FOREIGN KEY([class_id])
REFERENCES [dbo].[classes] ([class_id])
ON DELETE CASCADE
GO
ALTER TABLE [dbo].[menu_items]  WITH CHECK ADD FOREIGN KEY([restaurant_id])
REFERENCES [dbo].[restaurants] ([restaurant_id])
ON DELETE CASCADE
GO
ALTER TABLE [dbo].[order_items]  WITH CHECK ADD FOREIGN KEY([item_id])
REFERENCES [dbo].[menu_items] ([item_id])
GO
ALTER TABLE [dbo].[order_items]  WITH CHECK ADD FOREIGN KEY([order_id])
REFERENCES [dbo].[orders] ([order_id])
ON DELETE CASCADE
GO
ALTER TABLE [dbo].[orders]  WITH CHECK ADD FOREIGN KEY([restaurant_id])
REFERENCES [dbo].[restaurants] ([restaurant_id])
GO
ALTER TABLE [dbo].[orders]  WITH CHECK ADD FOREIGN KEY([student_id])
REFERENCES [dbo].[students] ([student_id])
GO
ALTER TABLE [dbo].[payments]  WITH CHECK ADD FOREIGN KEY([fee_id])
REFERENCES [dbo].[student_fees] ([fee_id])
ON DELETE CASCADE
GO
ALTER TABLE [dbo].[professors]  WITH CHECK ADD FOREIGN KEY([department_id])
REFERENCES [dbo].[departments] ([department_id])
GO
ALTER TABLE [dbo].[professors]  WITH CHECK ADD FOREIGN KEY([professor_id])
REFERENCES [dbo].[users] ([user_id])
ON DELETE CASCADE
GO
ALTER TABLE [dbo].[restaurants]  WITH CHECK ADD FOREIGN KEY([manager_id])
REFERENCES [dbo].[users] ([user_id])
GO
ALTER TABLE [dbo].[student_fees]  WITH CHECK ADD FOREIGN KEY([fee_type_id])
REFERENCES [dbo].[fee_types] ([fee_type_id])
GO
ALTER TABLE [dbo].[student_fees]  WITH CHECK ADD FOREIGN KEY([semester_id])
REFERENCES [dbo].[semesters] ([semester_id])
GO
ALTER TABLE [dbo].[student_fees]  WITH CHECK ADD FOREIGN KEY([student_id])
REFERENCES [dbo].[students] ([student_id])
ON DELETE CASCADE
GO
ALTER TABLE [dbo].[students]  WITH CHECK ADD FOREIGN KEY([department_id])
REFERENCES [dbo].[departments] ([department_id])
GO
ALTER TABLE [dbo].[students]  WITH CHECK ADD FOREIGN KEY([student_id])
REFERENCES [dbo].[users] ([user_id])
ON DELETE CASCADE
GO
ALTER TABLE [dbo].[trip_bookings]  WITH CHECK ADD FOREIGN KEY([student_id])
REFERENCES [dbo].[students] ([student_id])
ON DELETE CASCADE
GO
ALTER TABLE [dbo].[trip_bookings]  WITH CHECK ADD FOREIGN KEY([trip_id])
REFERENCES [dbo].[trips] ([trip_id])
ON DELETE CASCADE
GO
ALTER TABLE [dbo].[trips]  WITH CHECK ADD FOREIGN KEY([created_by])
REFERENCES [dbo].[users] ([user_id])
GO
ALTER TABLE [dbo].[attendance]  WITH CHECK ADD CHECK  (([status]='excused' OR [status]='absent' OR [status]='late' OR [status]='present'))
GO
ALTER TABLE [dbo].[courses]  WITH CHECK ADD CHECK  (([credit_hours]>=(1) AND [credit_hours]<=(6)))
GO
ALTER TABLE [dbo].[lecture_sessions]  WITH CHECK ADD  CONSTRAINT [ck_sessions_time] CHECK  (([end_time]>[start_time]))
GO
ALTER TABLE [dbo].[lecture_sessions] CHECK CONSTRAINT [ck_sessions_time]
GO
ALTER TABLE [dbo].[menu_items]  WITH CHECK ADD CHECK  (([price]>=(0)))
GO
ALTER TABLE [dbo].[order_items]  WITH CHECK ADD CHECK  (([quantity]>(0)))
GO
ALTER TABLE [dbo].[order_items]  WITH CHECK ADD CHECK  (([unit_price]>=(0)))
GO
ALTER TABLE [dbo].[orders]  WITH CHECK ADD CHECK  (([status]='cancelled' OR [status]='picked_up' OR [status]='ready' OR [status]='preparing' OR [status]='pending'))
GO
ALTER TABLE [dbo].[payments]  WITH CHECK ADD CHECK  (([amount]>(0)))
GO
ALTER TABLE [dbo].[payments]  WITH CHECK ADD CHECK  (([method]='bank_transfer' OR [method]='wallet' OR [method]='card' OR [method]='cash'))
GO
ALTER TABLE [dbo].[semesters]  WITH CHECK ADD  CONSTRAINT [ck_semesters_dates] CHECK  (([end_date]>[start_date]))
GO
ALTER TABLE [dbo].[semesters] CHECK CONSTRAINT [ck_semesters_dates]
GO
ALTER TABLE [dbo].[student_fees]  WITH CHECK ADD CHECK  (([amount]>(0)))
GO
ALTER TABLE [dbo].[students]  WITH CHECK ADD CHECK  (([academic_level]>=(1) AND [academic_level]<=(7)))
GO
ALTER TABLE [dbo].[trip_bookings]  WITH CHECK ADD CHECK  (([seats]>=(1) AND [seats]<=(5)))
GO
ALTER TABLE [dbo].[trip_bookings]  WITH CHECK ADD CHECK  (([status]='attended' OR [status]='cancelled' OR [status]='confirmed'))
GO
ALTER TABLE [dbo].[trips]  WITH CHECK ADD CHECK  (([capacity]>(0)))
GO
ALTER TABLE [dbo].[trips]  WITH CHECK ADD CHECK  (([price]>=(0)))
GO
ALTER TABLE [dbo].[trips]  WITH CHECK ADD CHECK  (([status]='completed' OR [status]='cancelled' OR [status]='closed' OR [status]='open'))
GO
ALTER TABLE [dbo].[trips]  WITH CHECK ADD  CONSTRAINT [ck_trips_time] CHECK  (([return_time]>[departure_time]))
GO
ALTER TABLE [dbo].[trips] CHECK CONSTRAINT [ck_trips_time]
GO
ALTER TABLE [dbo].[users]  WITH CHECK ADD CHECK  (([role]='service_provider' OR [role]='admin' OR [role]='professor' OR [role]='student'))
GO

/* ===================== Triggers ===================== */
/****** Object:  Trigger [dbo].[trg_announcements_updated] on [dbo].[announcements] ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE TRIGGER trg_announcements_updated ON announcements

AFTER UPDATE AS

BEGIN

    SET NOCOUNT ON;

    UPDATE a SET updated_at = SYSDATETIMEOFFSET()

    FROM announcements a JOIN inserted i ON i.announcement_id = a.announcement_id;

END;
GO

/****** Object:  Trigger [dbo].[trg_order_items_total] on [dbo].[order_items] ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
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

/****** Object:  Trigger [dbo].[trg_orders_updated] on [dbo].[orders] ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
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

/****** Object:  Trigger [dbo].[trg_trip_capacity] on [dbo].[trip_bookings] ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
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

/****** Object:  Trigger [dbo].[trg_users_updated] on [dbo].[users] ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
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

SET NOEXEC OFF
GO
