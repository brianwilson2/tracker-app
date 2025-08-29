import os

# Ensure working copy database is used
DB_FILE = "purchases.db"  # the DB your working forms already rely on
if not os.path.exists(DB_FILE):
    raise FileNotFoundError(f"Database {DB_FILE} not found. Cannot continue.")

import sqlite3
from datetime import datetime
from kivy.app import App
from kivy.uix.screenmanager import ScreenManager, Screen
from kivy.uix.boxayout import BoxLayout
from kivy.uix.gridlayout import GridLayout
from kivy.uix.label import Label
from kivy.uix.textinput import TextInput
from kivy.uix.button import Button
from kivy.uix.checkbox import CheckBox
from kivy.uix.spinner import Spinner
from kivy.uix.scrollview import ScrollView

# at the very top of your main.py



DB = "purchases.db"

def init_db():
    conn = sqlite3.connect(DB)
    c = conn.cursor()
    c.execute('''CREATE TABLE IF NOT EXISTS items (
                    id INTEGER PRIMARY KEY AUTOINCREMENT,
                    name TEXT NOT NULL,
                    description TEXT)''')
    c.execute('''CREATE TABLE IF NOT EXISTS orders (
                    id INTEGER PRIMARY KEY AUTOINCREMENT,
                    order_number TEXT UNIQUE,
                    project TEXT,
                    purchase_date TEXT,
                    seller TEXT,
                    postage REAL DEFAULT 0,
                    comments TEXT,
                    item_name TEXT)''')
    conn.commit()
    conn.close()



# --- Helper Functions ---
def get_projects():
    conn = sqlite3.connect(DB)
    c = conn.cursor()
    c.execute("SELECT name FROM projects")
    projects = [row[0] for row in c.fetchall()]
    conn.close()
    return projects

def add_project(name):
    conn = sqlite3.connect(DB)
    c = conn.cursor()
    c.execute("INSERT OR IGNORE INTO projects (name) VALUES (?)", (name,))
    conn.commit()
    conn.close()

# --- Screens ---
class MenuScreen(Screen):
    def __init__(self, **kwargs):
        super().__init__(**kwargs)
        layout = BoxLayout(orientation="vertical", spacing=10, padding=20)
        self.add_widget(layout)

        # Buttons
        btn_add_item = Button(text="Add Item")
        btn_add_item.bind(on_press=self.go_add_item)
        layout.add_widget(btn_add_item)

        btn_view_items = Button(text="View Items")
        btn_view_items.bind(on_press=self.go_view_items)
        layout.add_widget(btn_view_items)

        btn_add_order = Button(text="Add Order")
        btn_add_order.bind(on_press=self.go_add_order)
        layout.add_widget(btn_add_order)

        btn_view_orders = Button(text="View Orders")
        btn_view_orders.bind(on_press=self.go_view_orders)
        layout.add_widget(btn_view_orders)

        btn_out_items = Button(text="Outstanding Items")
        btn_out_items.bind(on_press=self.go_outstanding_items)
        layout.add_widget(btn_out_items)

        btn_out_orders = Button(text="Outstanding Orders")
        btn_out_orders.bind(on_press=self.go_outstanding_orders)
        layout.add_widget(btn_out_orders)

    # --- Navigation Functions ---
    def go_add_item(self, instance):
        self.manager.current = "add_item"

    def go_view_items(self, instance):
        self.manager.current = "view_items"

    def go_add_order(self, instance):
        self.manager.current = "add_order"

    def go_view_orders(self, instance):
        self.manager.current = "view_orders"

    def go_outstanding_items(self, instance):
        self.manager.current = "out_items"

    def go_outstanding_orders(self, instance):
        self.manager.current = "out_orders"

# --- Add Item Screen ---
class AddItemScreen(Screen):
    def __init__(self, **kwargs):
        super().__init__(**kwargs)
        self.editing_id = None  # None => new insert, int => update that id

        outer = BoxLayout(orientation="vertical", padding=10, spacing=10)

        # Scrollable form area (so it works on small screens)
        form_scroll = ScrollView(size_hint=(1, 0.9))
        form_layout = GridLayout(cols=2, spacing=5, size_hint_y=None)
        form_layout.bind(minimum_height=form_layout.setter('height'))

        # --- define inputs (multiline=False for single-line fields) ---
        self.name_input = TextInput(multiline=False)
        self.project_input = TextInput(multiline=False)
        self.price_input = TextInput(multiline=False)
        self.delivery_input = TextInput(multiline=False)         # <--- the name callers used
        self.arrived_input = TextInput(multiline=False)
        self.seller_input = TextInput(multiline=False)
        self.purchase_date_input = TextInput(multiline=False)
        self.comments_input = TextInput(multiline=False)
        self.item_ref_input = TextInput(multiline=False)
        self.link_input = TextInput(multiline=False)
        self.order_id_input = TextInput(multiline=False)

        # Backwards-compat alias (if some other code uses delivery_date_input)
        self.delivery_date_input = self.delivery_input

        fields = [
            ("Name", self.name_input),
            ("Project", self.project_input),
            ("Price", self.price_input),
            ("Delivery Date", self.delivery_input),
            ("Arrived", self.arrived_input),
            ("Seller", self.seller_input),
            ("Purchase Date", self.purchase_date_input),
            ("Comments", self.comments_input),
            ("Item Ref", self.item_ref_input),
            ("Link", self.link_input),
            ("Order ID", self.order_id_input),
        ]

        # Add label + widget rows; fix heights so layout doesn't collapse
        for label_text, widget in fields:
            lbl = Label(text=label_text, size_hint_y=None, height=40, halign="left", valign="middle")
            lbl.bind(size=lbl.setter('text_size'))  # proper text wrapping
            widget.size_hint_y = None
            widget.height = 40
            form_layout.add_widget(lbl)
            form_layout.add_widget(widget)

        form_scroll.add_widget(form_layout)
        outer.add_widget(form_scroll)

        # Buttons row
        btn_row = BoxLayout(size_hint_y=None, height=50, spacing=10)
        btn_save = Button(text="Save")
        btn_back = Button(text="Back")
        btn_save.bind(on_press=self.save_item)
        btn_back.bind(on_press=self.go_menu)
        btn_row.add_widget(btn_save)
        btn_row.add_widget(btn_back)
        outer.add_widget(btn_row)

        self.add_widget(outer)

    def save_item(self, instance):
        # Read strings; keep simple (validation can be added later)
        name = self.name_input.text.strip()
        project = self.project_input.text.strip()
        price_text = self.price_input.text.strip()
        delivery = self.delivery_input.text.strip()
        arrived = self.arrived_input.text.strip()
        seller = self.seller_input.text.strip()
        purchase_date = self.purchase_date_input.text.strip()
        comments = self.comments_input.text.strip()
        item_ref = self.item_ref_input.text.strip()
        link = self.link_input.text.strip()
        order_id = self.order_id_input.text.strip()

        # Convert price to float if possible, else None
        try:
            price = float(price_text) if price_text != "" else None
        except ValueError:
            price = None

        conn = sqlite3.connect(DB_FILE)
        c = conn.cursor()

        if self.editing_id is None:
            c.execute("""
                INSERT INTO purchases
                (name, project, price, delivery_date, arrived, seller, purchase_date, comments, item_ref, link, order_id)
                VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
            """, (name, project, price, delivery, arrived, seller, purchase_date, comments, item_ref, link, order_id))
        else:
            c.execute("""
                UPDATE purchases
                SET name=?, project=?, price=?, delivery_date=?, arrived=?, seller=?, purchase_date=?, comments=?, item_ref=?, link=?, order_id=?
                WHERE id=?
            """, (name, project, price, delivery, arrived, seller, purchase_date, comments, item_ref, link, order_id, self.editing_id))
            self.editing_id = None

        conn.commit()
        conn.close()

        # Clear form
        for w in [self.name_input, self.project_input, self.price_input, self.delivery_input,
                  self.arrived_input, self.seller_input, self.purchase_date_input,
                  self.comments_input, self.item_ref_input, self.link_input, self.order_id_input]:
            w.text = ""

        # Refresh view screen if present
        try:
            view_screen = self.manager.get_screen("view_items")
            if hasattr(view_screen, "refresh_items"):
                view_screen.refresh_items()
        except Exception:
            pass

        # Optionally go back to view screen
        self.manager.current = "view_items"

    def load_item_for_edit(self, item_row):
        """Populate the form with an existing DB row (item_row is the full row)."""
        if not item_row:
            return
        self.editing_id = item_row[0]
        # mapping assumes SELECT was: id, name, project, price, delivery_date, arrived, seller, purchase_date, comments, item_ref, link, order_id
        self.name_input.text = str(item_row[1] or "")
        self.project_input.text = str(item_row[2] or "")
        self.price_input.text = str(item_row[3] or "")
        self.delivery_input.text = str(item_row[4] or "")
        self.arrived_input.text = str(item_row[5] or "")
        self.seller_input.text = str(item_row[6] or "")
        self.purchase_date_input.text = str(item_row[7] or "")
        self.comments_input.text = str(item_row[8] or "")
        self.item_ref_input.text = str(item_row[9] or "")
        self.link_input.text = str(item_row[10] or "")
        self.order_id_input.text = str(item_row[11] or "")

    def go_menu(self, instance):
        self.manager.current = "menu"

# --- Add Orders Screen ---

class AddOrderScreen(Screen):
    def __init__(self, **kwargs):
        super().__init__(**kwargs)
        layout = BoxLayout(orientation='vertical', spacing=10, padding=20)

        # Input fields
        self.order_number_input = TextInput(hint_text="Order Number")
        self.project_input = TextInput(hint_text="Project")
        self.purchase_date_input = TextInput(hint_text="Purchase Date")
        self.seller_input = TextInput(hint_text="Supplier Name")
        self.postage_input = TextInput(hint_text="Postage", input_filter='float')
        self.comments_input = TextInput(hint_text="Comments")
        self.item_name_input = TextInput(hint_text="Item Name (optional)")

        # Buttons
        btn_save = Button(text="Save Order")
        btn_save.bind(on_press=self.save_order)
        btn_back = Button(text="Back to Menu")
        btn_back.bind(on_press=self.go_menu)

        # Add widgets to layout
        layout.add_widget(self.order_number_input)
        layout.add_widget(self.project_input)
        layout.add_widget(self.purchase_date_input)
        layout.add_widget(self.seller_input)
        layout.add_widget(self.postage_input)
        layout.add_widget(self.comments_input)
        layout.add_widget(self.item_name_input)
        layout.add_widget(btn_save)
        layout.add_widget(btn_back)

        self.add_widget(layout)

    def save_order(self, instance):
        order_number = self.order_number_input.text.strip()
        project = self.project_input.text.strip()
        purchase_date = self.purchase_date_input.text.strip()
        seller = self.seller_input.text.strip()
        postage = self.postage_input.text.strip()
        comments = self.comments_input.text.strip()
        item_name = self.item_name_input.text.strip()

        if order_number and seller:  # minimal required fields
            try:
                conn = sqlite3.connect(DB_FILE)
                c = conn.cursor()
                c.execute("""
                    INSERT INTO orders 
                    (order_number, project, purchase_date, seller, postage, comments, item_name)
                    VALUES (?, ?, ?, ?, ?, ?, ?)
                """, (order_number, project, purchase_date, seller, float(postage) if postage else 0, comments, item_name))
                conn.commit()
                conn.close()

                # clear inputs
                self.order_number_input.text = ""
                self.project_input.text = ""
                self.purchase_date_input.text = ""
                self.seller_input.text = ""
                self.postage_input.text = ""
                self.comments_input.text = ""
                self.item_name_input.text = ""
            except sqlite3.Error as e:
                print(f"Database error: {e}")

    def go_menu(self, instance):
        self.manager.current = "menu"


# --- View Orders Screen ---
class ViewOrdersScreen(Screen):
    def __init__(self, **kwargs):
        super().__init__(**kwargs)
        self.layout = BoxLayout(orientation="vertical", spacing=10, padding=10)
        self.add_widget(self.layout)
        self.refresh_orders()

    def refresh_orders(self):
        self.layout.clear_widgets()
        conn = sqlite3.connect(DB)
        c = conn.cursor()
        c.execute("SELECT * FROM orders")
        rows = c.fetchall()
        conn.close()
        for o in rows:
            try:
                postage = float(o[4]) if o[4] else 0.0
            except ValueError:
                postage = 0.0
            self.layout.add_widget(Label(text=f"{o[1]} | Date: {o[2]} | Seller: {o[3]} | Postage: £{postage:.2f} | {o[5]}"))

        btn_back = Button(text="Back")
        btn_back.bind(on_press=self.go_back)
        self.layout.add_widget(btn_back)

    def go_back(self, instance):
        self.manager.current = "menu"

# --- Outstanding Items Screen ---
class OutstandingItemsScreen(Screen):
    def __init__(self, **kwargs):
        super().__init__(**kwargs)
        self.layout = BoxLayout(orientation="vertical", spacing=10, padding=10)
        self.add_widget(self.layout)
        self.refresh_outstanding()

    def refresh_outstanding(self):
        self.layout.clear_widgets()
        conn = sqlite3.connect(DB)
        c = conn.cursor()
        c.execute("SELECT * FROM purchases WHERE arrived='No'")
        rows = c.fetchall()
        conn.close()
        for r in rows:
            self.layout.add_widget(Label(text=f"{r[1]} | Project: {r[2]} | £{r[3]:.2f} | Delivery: {r[4]}"))

        btn_back = Button(text="Back")
        btn_back.bind(on_press=self.go_back)
        self.layout.add_widget(btn_back)

    def go_back(self, instance):
        self.manager.current = "menu"

# --- Outstanding Orders Screen ---
class OutstandingOrdersScreen(Screen):
    def __init__(self, **kwargs):
        super().__init__(**kwargs)
        self.layout = BoxLayout(orientation="vertical", spacing=10, padding=10)
        self.add_widget(self.layout)
        self.refresh_outstanding()

    def refresh_outstanding(self):
        self.layout.clear_widgets()
        conn = sqlite3.connect(DB)
        c = conn.cursor()
        c.execute("SELECT * FROM orders")
        rows = c.fetchall()
        conn.close()
        for o in rows:
            self.layout.add_widget(Label(text=f"{o[1]} | Date: {o[2]} | Seller: {o[3]} | Postage: {o[4]}"))

        btn_back = Button(text="Back")
        btn_back.bind(on_press=self.go_back)
        self.layout.add_widget(btn_back)

    def go_back(self, instance):
        self.manager.current = "menu"

# --- Main App ---
class TrackerApp(App):
    def build(self):
        sm = ScreenManager()
        sm.add_widget(MenuScreen(name="menu"))
        sm.add_widget(AddItemScreen(name="add_item"))
        sm.add_widget(ViewItemsScreen(name="view_items"))
        sm.add_widget(AddOrderScreen(name="add_order"))
        sm.add_widget(ViewOrdersScreen(name="view_orders"))
        sm.add_widget(OutstandingItemsScreen(name="out_items"))
        sm.add_widget(OutstandingOrdersScreen(name="out_orders"))
        return sm

if __name__ == "__main__":
    TrackerApp().run()
