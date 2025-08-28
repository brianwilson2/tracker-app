import os

# Ensure working copy database is used
DB_FILE = "purchases.db"  # the DB your working forms already rely on
if not os.path.exists(DB_FILE):
    raise FileNotFoundError(f"Database {DB_FILE} not found. Cannot continue.")

import sqlite3
from datetime import datetime
from kivy.app import App
from kivy.uix.screenmanager import ScreenManager, Screen
from kivy.uix.boxlayout import BoxLayout
from kivy.uix.gridlayout import GridLayout
from kivy.uix.label import Label
from kivy.uix.textinput import TextInput
from kivy.uix.button import Button
from kivy.uix.checkbox import CheckBox
from kivy.uix.spinner import Spinner
from kivy.uix.scrollview import ScrollView


DB = "purchases.db"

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
        layout = GridLayout(cols=2, row_force_default=True, row_default_height=40, spacing=5, padding=10)
        self.add_widget(layout)

        # Fields
        self.fields = {}
        labels = ["Item", "Project", "Purchase Date (dd/mm/yyyy)", "Seller", "Delivery Date", "Arrived", "Price (£)", "Comments", "Order Number", "Link"]
        for label in labels:
            layout.add_widget(Label(text=label, size_hint_x=0.2))
            if label == "Project":
                self.fields[label] = Spinner(text="Select Project", values=get_projects())
                layout.add_widget(self.fields[label])
            elif label == "Arrived":
                box = BoxLayout(orientation="horizontal", spacing=5)
                self.fields[label] = CheckBox()
                box.add_widget(self.fields[label])
                box.add_widget(Label(text="Arrived"))
                layout.add_widget(box)
            else:
                self.fields[label] = TextInput()
                layout.add_widget(self.fields[label])

        # Buttons
        btn_save = Button(text="Save")
        btn_save.bind(on_press=self.save_item)
        layout.add_widget(btn_save)

        btn_back = Button(text="Back")
        btn_back.bind(on_press=self.go_back)
        layout.add_widget(btn_back)

    def save_item(self, instance):
        conn = sqlite3.connect(DB)
        c = conn.cursor()
        # Insert values
        values = (
            self.fields["Item"].text,
            self.fields["Project"].text,
            float(self.fields["Price (£)"].text) if self.fields["Price (£)"].text else 0,
            self.fields["Delivery Date"].text,
            "Yes" if self.fields["Arrived"].active else "No",
            self.fields["Seller"].text,
            self.fields["Purchase Date (dd/mm/yyyy)"].text,
            self.fields["Comments"].text,
            self.fields["Order Number"].text,
            self.fields["Link"].text
        )
        c.execute("""
            INSERT INTO purchases (name, project, price, delivery_date, arrived, seller, purchase_date, comments, item_ref, link)
            VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
        """, values)
        conn.commit()
        conn.close()
        self.manager.current = "menu"

    def go_back(self, instance):
        self.manager.current = "menu"

# --- Add Order Screen ---
class AddOrderScreen(Screen):
    def __init__(self, **kwargs):
        super().__init__(**kwargs)
        layout = GridLayout(cols=2, row_force_default=True, row_default_height=40, spacing=5, padding=10)
        self.add_widget(layout)

        self.fields = {}
        labels = ["Order Number", "Purchase Date (dd/mm/yyyy)", "Seller", "Postage (£)", "Comments"]
        for label in labels:
            layout.add_widget(Label(text=label, size_hint_x=0.2))
            self.fields[label] = TextInput()
            layout.add_widget(self.fields[label])

        # Buttons
        btn_save = Button(text="Save Order")
        btn_save.bind(on_press=self.save_order)
        layout.add_widget(btn_save)

        btn_back = Button(text="Back")
        btn_back.bind(on_press=self.go_back)
        layout.add_widget(btn_back)

    def save_order(self, instance):
        conn = sqlite3.connect(DB)
        c = conn.cursor()
        values = (
            self.fields["Order Number"].text,
            self.fields["Purchase Date (dd/mm/yyyy)"].text,
            self.fields["Seller"].text,
            float(self.fields["Postage (£)"].text) if self.fields["Postage (£)"].text else 0.0,
            self.fields["Comments"].text
        )
        c.execute("""
            INSERT INTO orders (order_number, purchase_date, seller, postage, comments)
            VALUES (?, ?, ?, ?, ?)
        """, values)
        conn.commit()
        conn.close()
        self.manager.current = "menu"

    def go_back(self, instance):
        self.manager.current = "menu"

# --- View Items Screen ---
class ViewItemsScreen(Screen):
    def __init__(self, **kwargs):
        super().__init__(**kwargs)
        self.layout = BoxLayout(orientation='vertical')
        self.scroll = ScrollView()
        self.grid = GridLayout(cols=14, spacing=10, size_hint_y=None)  # 12 columns + 2 for buttons
        self.grid.bind(minimum_height=self.grid.setter('height'))
        self.scroll.add_widget(self.grid)
        self.layout.add_widget(self.scroll)

        btn_back = Button(text="Back to Menu", size_hint_y=None, height=50)
        btn_back.bind(on_press=self.go_menu)
        self.layout.add_widget(btn_back)
        self.add_widget(self.layout)

    def on_pre_enter(self, *args):
        self.refresh_items()

    def refresh_items(self):
        self.grid.clear_widgets()
        conn = sqlite3.connect(DB_FILE)
        c = conn.cursor()
        c.execute("""
            SELECT id, name, project, price, delivery_date, arrived, seller, 
                   purchase_date, comments, item_ref, link, order_id 
            FROM purchases
        """)
        rows = c.fetchall()
        conn.close()

        for r in rows:
            # Display all columns except id
            for value in r[1:]:
                self.grid.add_widget(Label(text=str(value), size_hint_y=None, height=40))
            
            # Add Modify/Delete buttons
            btn_mod = Button(text="Modify", size_hint_y=None, height=40)
            btn_mod.bind(on_press=self.named_modify_item(r[0]))
            btn_del = Button(text="Delete", size_hint_y=None, height=40)
            btn_del.bind(on_press=self.named_delete_item(r[0]))
            self.grid.add_widget(btn_mod)
            self.grid.add_widget(btn_del)

    def named_modify_item(self, item_id):
        def _modify(instance):
            print(f"Modify purchase {item_id} (Placeholder)")
            # You can later replace this with actual modification logic
        return _modify

    def named_delete_item(self, item_id):
        def _delete(instance):
            conn = sqlite3.connect(DB_FILE)
            c = conn.cursor()
            c.execute("DELETE FROM purchases WHERE id=?", (item_id,))
            conn.commit()
            conn.close()
            self.refresh_items()
        return _delete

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
