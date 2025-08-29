import sqlite3

# Paths to databases
OLD_DB = "last_tracker/purchases.db"
NEW_DB = "tracker.db"

# Connect to new DB
conn_new = sqlite3.connect(NEW_DB)
c_new = conn_new.cursor()

# Attach old DB
c_new.execute(f"ATTACH DATABASE '{OLD_DB}' AS old_db")

# Copy projects
c_new.execute("""
INSERT OR IGNORE INTO projects(id, name)
SELECT id, name FROM old_db.projects
""")

# Copy orders
c_new.execute("""
INSERT OR IGNORE INTO orders(id, order_number, project, purchase_date, seller, postage, comments)
SELECT id, order_number, project, purchase_date, seller, postage, comments FROM old_db.orders
""")

# Copy purchases
c_new.execute("""
INSERT OR IGNORE INTO purchases(id, name, project, price, delivery_date, arrived, seller, purchase_date, comments, item_ref, link, order_id)
SELECT id, name, project, price, delivery_date, arrived, seller, purchase_date, comments, item_ref, link, order_id
FROM old_db.purchases
""")

# Commit and close
conn_new.commit()
c_new.execute("DETACH DATABASE old_db")
conn_new.close()

print("Data copied from old_tracker.db into trackers.db successfully.")
