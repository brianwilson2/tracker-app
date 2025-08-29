import sqlite3
from kivy.app import App
from kivy.uix.screenmanager import ScreenManager, Screen
from kivy.uix.boxlayout import BoxLayout
from kivy.uix.gridlayout import GridLayout
from kivy.uix.label import Label
from kivy.uix.button import Button
from kivy.uix.scrollview import ScrollView
from kivy.uix.textinput import TextInput

DB_FILE = "purchases.db"  # original DB file from your saved copy

# ---------------- Database ----------------
def init_db():
    conn = sqlite3.connect(DB_FILE)
    c = conn.cursor()
    c.execute('''CREATE TABLE IF NOT EXISTS items (
                    id INTEGER PRIMARY KEY AUTOINCREMENT,
                    name TEXT NOT NULL,
                    description TEXT)''')
    c.execute('''CREATE TABLE IF NOT EXISTS orders (
                    id INTEGER PRIMARY KEY AUTOINCREMENT,
                    item_name TEXT NOT NULL,
                    status TEXT DEFAULT 'outstanding')''')
    conn.commit()
    conn.close()

# ---------------- Screens ----------------
class MenuScreen(Screen):
    def __init__(self, **kwargs):
        super().__init__(**kwargs)
        layout = BoxLayout(orientation='vertical', spacing=10, padding=20)

        # Items menu
        items_box = BoxLayout(orientation='horizontal', size_hint_y=None, height=50, spacing=10)
        btn_add_items = Button(text="Add Item")
        btn_add_items.bind(on_press=self.go_add_item)
        btn_view_items = Button(text="View Items")
        btn_view_items.bind(on_press=self.go_view_items)
        items_box.add_widget(btn_add_items)
        items_box.add_widget(btn_view_items)
        layout.add_widget(Label(text="Items", size_hint_y=None, height=30))
        layout.add_widget(items_box)

        # Orders menu
        orders_box = BoxLayout(orientation='horizontal', size_hint_y=None, height=50, spacing=10)
        btn_add_orders = Button(text="Add Order")
        btn_add_orders.bind(on_press=self.go_add_order)
        btn_view_orders = Button(text="View Orders")
        btn_view_orders.bind(on_press=self.go_view_orders)
        orders_box.add_widget(btn_add_orders)
        orders_box.add_widget(btn_view_orders)
        layout.add_widget(Label(text="Orders", size_hint_y=None, height=30))
        layout.add_widget(orders_box)

        # Outstanding menu
        outstanding_box = BoxLayout(orientation='horizontal', size_hint_y=None, height=50, spacing=10)
        btn_out_items = Button(text="Outstanding Items")
        btn_out_items.bind(on_press=self.go_outstanding_items)
        btn_out_orders = Button(text="Outstanding Orders")
        btn_out_orders.bind(on_press=self.go_outstanding_orders)
        outstanding_box.add_widget(btn_out_items)
        outstanding_box.add_widget(btn_out_orders)
        layout.add_widget(Label(text="Outstanding", size_hint_y=None, height=30))
        layout.add_widget(outstanding_box)

        self.add_widget(layout)

    # Navigation functions
    def go_add_item(self, instance): self.manager.current = "add_item"
    def go_view_items(self, instance): self.manager.current = "view_items"
    def go_add_order(self, instance): self.manager.current = "add_order"
    def go_view_orders(self, instance): self.manager.current = "view_orders"
    def go_outstanding_items(self, instance): self.manager.current = "outstanding_items"
    def go_outstanding_orders(self, instance): self.manager.current = "outstanding_orders"

# ---------------- Items ----------------
class AddItemScreen(Screen):
    def __init__(self, **kwargs):
        super().__init__(**kwargs)
        layout = BoxLayout(orientation='vertical', spacing=10, padding=20)
        self.name_input = TextInput(hint_text="Item Name")
        self.desc_input = TextInput(hint_text="Description")
        btn_save = Button(text="Save Item")
        btn_save.bind(on_press=self.save_item)
        btn_back = Button(text="Back to Menu")
        btn_back.bind(on_press=self.go_menu)
        layout.add_widget(self.name_input)
        layout.add_widget(self.desc_input)
        layout.add_widget(btn_save)
        layout.add_widget(btn_back)
        self.add_widget(layout)

    def save_item(self, instance):
        name = self.name_input.text.strip()
        desc = self.desc_input.text.strip()
        if name:
            conn = sqlite3.connect(DB_FILE)
            c = conn.cursor()
            c.execute("INSERT INTO items (name, description) VALUES (?, ?)", (name, desc))
            conn.commit()
            conn.close()
            self.name_input.text = ""
            self.desc_input.text = ""

    def go_menu(self, instance): self.manager.current = "menu"


class ViewItemsScreen(Screen):
    def __init__(self, **kwargs):
        super().__init__(**kwargs)
        self.layout = BoxLayout(orientation='vertical')
        self.scroll = ScrollView()
        self.grid = GridLayout(cols=4, spacing=10, size_hint_y=None)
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
        c.execute("SELECT id, name, description FROM items")
        rows = c.fetchall()
        conn.close()
        for r in rows:
            self.grid.add_widget(Label(text=f"{r[1]} - {r[2]}", size_hint_y=None, height=40))
            btn_mod = Button(text="Modify", size_hint_y=None, height=40)
            btn_mod.bind(on_press=lambda inst, rid=r[0]: self.modify_item(rid))
            btn_del = Button(text="Delete", size_hint_y=None, height=40)
            btn_del.bind(on_press=lambda inst, rid=r[0]: self.delete_item(rid))
            self.grid.add_widget(btn_mod)
            self.grid.add_widget(btn_del)

    def modify_item(self, item_id):
        print(f"Modify item {item_id} (Placeholder)")

    def delete_item(self, item_id):
        conn = sqlite3.connect(DB_FILE)
        c = conn.cursor()
        c.execute("DELETE FROM items WHERE id=?", (item_id,))
        conn.commit()
        conn.close()
        self.refresh_items()

    def go_menu(self, instance): self.manager.current = "menu"

# ---------------- Orders ----------------
class AddOrderScreen(Screen):
    def __init__(self, **kwargs):
        super().__init__(**kwargs)
        layout = BoxLayout(orientation='vertical', spacing=10, padding=20)
        self.item_input = TextInput(hint_text="Item Name")
        btn_save = Button(text="Save Order")
        btn_save.bind(on_press=self.save_order)
        btn_back = Button(text="Back to Menu")
        btn_back.bind(on_press=self.go_menu)
        layout.add_widget(self.item_input)
        layout.add_widget(btn_save)
        layout.add_widget(btn_back)
        self.add_widget(layout)

    def save_order(self, instance):
        item_name = self.item_input.text.strip()
        if item_name:
            conn = sqlite3.connect(DB_FILE)
            c = conn.cursor()
            c.execute("INSERT INTO orders (item_name) VALUES (?)", (item_name,))
            conn.commit()
            conn.close()
            self.item_input.text = ""

    def go_menu(self, instance): self.manager.current = "menu"


class ViewOrdersScreen(Screen):
    def __init__(self, **kwargs):
        super().__init__(**kwargs)
        self.layout = BoxLayout(orientation='vertical')
        self.scroll = ScrollView()
        self.grid = GridLayout(cols=4, spacing=10, size_hint_y=None)
        self.grid.bind(minimum_height=self.grid.setter('height'))
        self.scroll.add_widget(self.grid)
        self.layout.add_widget(self.scroll)
        btn_back = Button(text="Back to Menu", size_hint_y=None, height=50)
        btn_back.bind(on_press=self.go_menu)
        self.layout.add_widget(btn_back)
        self.add_widget(self.layout)

    def on_pre_enter(self, *args):
        self.refresh_orders()

    def refresh_orders(self):
        self.grid.clear_widgets()
        conn = sqlite3.connect(DB_FILE)
        c = conn.cursor()
        c.execute("SELECT id, item_name, status FROM orders")
        rows = c.fetchall()
        conn.close()
        for r in rows:
            self.grid.add_widget(Label(text=f"{r[1]} ({r[2]})", size_hint_y=None, height=40))
            btn_mod = Button(text="Modify", size_hint_y=None, height=40)
            btn_mod.bind(on_press=lambda inst, rid=r[0]: self.modify_order(rid))
            btn_del = Button(text="Delete", size_hint_y=None, height=40)
            btn_del.bind(on_press=lambda inst, rid=r[0]: self.delete_order(rid))
            self.grid.add_widget(btn_mod)
            self.grid.add_widget(btn_del)

    def modify_order(self, order_id):
        conn = sqlite3.connect(DB_FILE)
        c = conn.cursor()
        c.execute("UPDATE orders SET status='received' WHERE id=?", (order_id,))
        conn.commit()
        conn.close()
        self.refresh_orders()

    def delete_order(self, order_id):
        conn = sqlite3.connect(DB_FILE)
        c = conn.cursor()
        c.execute("DELETE FROM orders WHERE id=?", (order_id,))
        conn.commit()
        conn.close()
        self.refresh_orders()

    def go_menu(self, instance): self.manager.current = "menu"

# ---------------- Outstanding ----------------
class OutstandingItemsScreen(Screen):
    def __init__(self, **kwargs):
        super().__init__(**kwargs)
        layout = BoxLayout(orientation='vertical', spacing=10, padding=20)
        layout.add_widget(Label(text="(Outstanding items go here)"))
        btn_back = Button(text="Back to Menu")
        btn_back.bind(on_press=self.go_menu)
        layout.add_widget(btn_back)
        self.add_widget(layout)

    def go_menu(self, instance): self.manager.current = "menu"


class OutstandingOrdersScreen(Screen):
    def __init__(self, **kwargs):
        super().__init__(**kwargs)
        layout = BoxLayout(orientation='vertical', spacing=10, padding=20)
        layout.add_widget(Label(text="(Outstanding orders go here)"))
        btn_back = Button(text="Back to Menu")
        btn_back.bind(on_press=self.go_menu)
        layout.add_widget(btn_back)
        self.add_widget(layout)

    def go_menu(self, instance): self.manager.current = "menu"


# ---------------- App ----------------
class TrackerApp(App):
    def build(self):
        init_db()
        sm = ScreenManager()
        sm.add_widget(MenuScreen(name="menu"))
        sm.add_widget(AddItemScreen(name="add_item"))
        sm.add_widget(ViewItemsScreen(name="view_items"))
        sm.add_widget(AddOrderScreen(name="add_order"))
        sm.add_widget(ViewOrdersScreen(name="view_orders"))
        sm.add_widget(OutstandingItemsScreen(name="outstanding_items"))
        sm.add_widget(OutstandingOrdersScreen(name="outstanding_orders"))
        return sm


if __name__ == "__main__":
    TrackerApp().run()
