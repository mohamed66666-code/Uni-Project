
import pyodbc

CONN_STR = (
    "DRIVER={ODBC Driver 18 for SQL Server};"
    "SERVER=localhost\\SQLEXPRESS;"
    "DATABASE=univ_db;"
    "Trusted_Connection=yes;"
    "TrustServerCertificate=yes;"
)

conn = pyodbc.connect(CONN_STR)
cursor = conn.cursor()

for table in ["staff", "professor", "student"]:
    print(f"\n=== {table.upper()} CONSTRAINTS ===")

    cursor.execute("""
        SELECT name, definition
        FROM sys.check_constraints
        WHERE parent_object_id = OBJECT_ID(?)
    """, f"dbo.{table}")

    for row in cursor.fetchall():
        print(row)

conn.close()
