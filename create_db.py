import sqlite3

DB_FILE = "tracker.db"

conn = sqlite3.connect(DB_FILE)
c = conn.cursor()

c.execute('''CREATE TABLE IF NOT EXISTS projects (
                id INTEGER PRIMARY KEY AUTOINCREMENT,
                name TEXT NOT NULL UNIQUE,
                description TEXT)''')

c.execute('''CREATE TABLE IF NOT EXISTS orders (
                id INTEGER PRIMARY KEY AUTOINCREMENT,
                order_number TEXT UNIQUE,
                project_id INTEGER,
                purchase_date TEXT,
                seller TEXT,
                postage REAL DEFAULT 0,
                comments TEXT,
                FOREIGN KEY(project_id) REFERENCES projects(id))''')

c.execute('''CREATE TABLE IF NOT EXISTS purchases (
                id INTEGER PRIMARY KEY AUTOINCREMENT,
                name TEXT,
                project_id INTEGER,
                order_id INTEGER,
                price REAL,
                delivery_date TEXT,
                arrived TEXT,
                seller TEXT,
                purchase_date TEXT,
                comments TEXT,
                item_ref TEXT,
                link TEXT,
                FOREIGN KEY(project_id) REFERENCES projects(id),
                FOREIGN KEY(order_id) REFERENCES orders(id))''')

conn.commit()
conn.close()
