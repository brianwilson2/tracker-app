import sqlite3

DB_FILE = "purchases.db"  # make sure this is your working DB

conn = sqlite3.connect(DB_FILE)
c = conn.cursor()

# List tables
c.execute("SELECT name FROM sqlite_master WHERE type='table';")
tables = c.fetchall()
print("Tables:", tables)

# Show contents of items table
c.execute("SELECT * FROM items;")
rows = c.fetchall()
print("Rows in items table:")
for r in rows:
    print(r)

conn.close()
