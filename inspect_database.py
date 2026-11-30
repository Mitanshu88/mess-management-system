import sqlite3

db_path = r"C:\Users\ADMIN\Documents\armess_database.sqlite"

connection = sqlite3.connect(db_path)
cursor = connection.cursor()

print("========== DATABASE TABLES ==========")

tables = cursor.execute(
    "SELECT name FROM sqlite_master WHERE type='table'"
).fetchall()

for table in tables:
    print(table[0])

print("\n========== SCHEMA VERSION ==========")
print(cursor.execute("PRAGMA user_version").fetchone())

print("\n========== STAFF USERS COLUMNS ==========")

columns = cursor.execute(
    "PRAGMA table_info(staff_users)"
).fetchall()

for column in columns:
    print(column[1], "| Type:", column[2])

connection.close()
