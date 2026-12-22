import pyodbc

conn_str = (
    "DRIVER={ODBC Driver 18 for SQL Server};"
    "SERVER=localhost\\SQLEXPRESS;"
    "DATABASE=univ_db;"
    "Trusted_Connection=yes;"
    "TrustServerCertificate=yes;"
)

try:
    conn = pyodbc.connect(conn_str)
    cursor = conn.cursor()

    cursor.execute("""
        SELECT user_id, full_name, email, role
        FROM dbo.users
    """)

    rows = cursor.fetchall()

    print("\n--- USERS IN DATABASE ---")
    for row in rows:
        print(row)

    if not rows:
        print("No users found.")

    conn.close()

except Exception as e:
    print("DATABASE ERROR:", e)