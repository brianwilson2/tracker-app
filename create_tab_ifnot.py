import sqlite3

def init_db():
    conn = sqlite3.connect("tracker.db")
    c = conn.cursor()

    # Suppliers table
    c.execute("""
        CREATE TABLE IF NOT EXISTS suppliers (
            supplier_id INTEGER PRIMARY KEY AUTOINCREMENT,
            name TEXT NOT NULL UNIQUE,
            website TEXT,
            address TEXT
        )
    """)

    # Orders table
    c.execute("""
        CREATE TABLE IF NOT EXISTS orders (
            order_id INTEGER PRIMARY KEY AUTOINCREMENT,
            supplier_id INTEGER,
            order_number TEXT,
            project TEXT,
            purchase_date TEXT,
            postage REAL,
            comments TEXT,
            FOREIGN KEY (supplier_id) REFERENCES suppliers(supplier_id)
        )
    """)

    conn.commit()
    conn.close()
