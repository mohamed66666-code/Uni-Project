
import pyodbc
import bcrypt

CONN_STR = (
    "DRIVER={ODBC Driver 18 for SQL Server};"
    "SERVER=localhost\\SQLEXPRESS;"
    "DATABASE=univ_db;"
    "Trusted_Connection=yes;"
    "TrustServerCertificate=yes;"
)

EMAIL = "student.demo@univ.local"
PASSWORD = "Student@12345"

conn = pyodbc.connect(CONN_STR)
cursor = conn.cursor()

try:
    # Find an existing student without a user account
    cursor.execute("""
        SELECT TOP 1 s.student_id, s.full_name, s.email
        FROM dbo.student s
        LEFT JOIN dbo.users u ON u.user_id = s.student_id
        WHERE u.user_id IS NULL
        ORDER BY s.student_id
    """)

    student = cursor.fetchone()

    if not student:
        raise Exception(
            "No student record available without a user account."
        )

    student_id, full_name, student_email = student

    password_hash = bcrypt.hashpw(
        PASSWORD.encode("utf-8"),
        bcrypt.gensalt()
    ).decode("utf-8")

    cursor.execute("""
        INSERT INTO dbo.users
            (user_id, full_name, email, password_hash, role)
        VALUES (?, ?, ?, ?, ?)
    """, (
        student_id,
        full_name,
        EMAIL,
        password_hash,
        "student"
    ))

    conn.commit()

    print("Student account created successfully!")
    print("Email:", EMAIL)
    print("Password:", PASSWORD)
    print("User ID:", student_id)

except Exception as e:
    conn.rollback()
    print("ERROR:", e)

finally:
    conn.close()
