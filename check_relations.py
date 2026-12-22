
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

print("=== FOREIGN KEY DETAILS ===")

cursor.execute("""
SELECT
    fk.name,
    OBJECT_NAME(fkc.parent_object_id) AS child_table,
    COL_NAME(fkc.parent_object_id, fkc.parent_column_id) AS child_column,
    OBJECT_NAME(fkc.referenced_object_id) AS parent_table,
    COL_NAME(fkc.referenced_object_id, fkc.referenced_column_id) AS parent_column
FROM sys.foreign_key_columns fkc
JOIN sys.foreign_keys fk
    ON fk.object_id = fkc.constraint_object_id
WHERE OBJECT_NAME(fkc.parent_object_id) IN ('users', 'student', 'professor')
   OR OBJECT_NAME(fkc.referenced_object_id) IN ('users', 'student', 'professor')
""")

for row in cursor.fetchall():
    print(row)

for table in ["student", "professor", "users"]:
    print(f"\n=== {table.upper()} COLUMNS ===")

    cursor.execute("""
    SELECT COLUMN_NAME, DATA_TYPE, IS_NULLABLE
    FROM INFORMATION_SCHEMA.COLUMNS
    WHERE TABLE_NAME = ?
    ORDER BY ORDINAL_POSITION
    """, table)

    for row in cursor.fetchall():
        print(row)

    print(f"\n=== EXISTING {table.upper()} ROWS ===")

    cursor.execute(f"SELECT TOP 5 * FROM dbo.[{table}]")
    for row in cursor.fetchall():
        print(row)

conn.close()
