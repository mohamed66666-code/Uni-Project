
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

for table in ["staff", "professor", "department"]:
    print(f"\n===== {table.upper()} =====")

    cursor.execute("""
        SELECT
            c.name,
            t.name,
            c.is_nullable,
            c.is_identity,
            dc.definition
        FROM sys.columns c
        JOIN sys.types t ON c.user_type_id = t.user_type_id
        LEFT JOIN sys.default_constraints dc
            ON c.default_object_id = dc.object_id
        WHERE c.object_id = OBJECT_ID(?)
        ORDER BY c.column_id
    """, f"dbo.{table}")

    for row in cursor.fetchall():
        print(row)

    print("Existing records:")
    cursor.execute(f"SELECT TOP 5 * FROM dbo.[{table}]")

    for row in cursor.fetchall():
        print(row)

conn.close()
