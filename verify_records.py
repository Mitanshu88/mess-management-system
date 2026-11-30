import sqlite3

db_path = r"C:\Users\ADMIN\Documents\armess_database.sqlite"

connection = sqlite3.connect(db_path)
cursor = connection.cursor()

print("========== DEPARTMENTS ==========")

for row in cursor.execute(
    "SELECT department_code, department_name FROM departments"
):
    print(row)

print("\n========== USER ROLES ==========")

for row in cursor.execute(
    "SELECT role_code, role_name FROM user_roles"
):
    print(row)

print("\n========== STAFF RECORD SUMMARY ==========")

print("Total staff:",
      cursor.execute("SELECT COUNT(*) FROM staff_users").fetchone()[0])

print("Active staff:",
      cursor.execute("SELECT COUNT(*) FROM staff_users WHERE is_active = 1").fetchone()[0])

print("Inactive staff:",
      cursor.execute("SELECT COUNT(*) FROM staff_users WHERE is_active = 0").fetchone()[0])

connection.close()
