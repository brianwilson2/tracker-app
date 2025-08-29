import sqlite3
from kivy.app import App
from kivy.uix.screenmanager import ScreenManager, Screen
from kivy.uix.boxlayout import BoxLayout
from kivy.uix.gridlayout import GridLayout
from kivy.uix.label import Label
from kivy.uix.button import Button
from kivy.uix.scrollview import ScrollView
from kivy.uix.textinput import TextInput
from kivy.uix.spinner import Spinner


DB_FILE = "tracker.db"  # your DB file

# ---------------- Database ----------------
def init_db():
    conn = sqlite3.connect(DB_FILE)
    c = conn.cursor()

    # Orders table
    c.execute('''CREATE TABLE IF NOT EXISTS orders (
                    id INTEGER PRIMARY KEY AUTOINCREMENT,
                    order_number TEXT UNIQUE,
                    project TEXT,
                    purchase_date TEXT,
                    seller TEXT,
                    postage REAL DEFAULT 0,
                    comments TEXT
                )''')

    # Projects table
    c.execute('''CREATE TABLE IF NOT EXISTS projects (
                    id INTEGER PRIMARY KEY AUTOINCREMENT,
                    name TEXT UNIQUE
                )''')

    # Purchases table
    c.execute('''CREATE TABLE IF NOT EXISTS purchases (
                    id INTEGER PRIMARY KEY AUTOINCREMENT,
                    name TEXT,
                    project_id INTEGER,
                    price REAL,
                    delivery_date TEXT,
                    arrived TEXT,
                    seller TEXT,
                    purchase_date TEXT,
                    comments TEXT,
                    item_ref TEXT,
                    link TEXT,
                    order_id INTEGER,
                    FOREIGN KEY(order_id) REFERENCES orders(id),
                    FOREIGN KEY(project_id) REFERENCES projects(id)
                )''')
    conn.commit()
    conn.close()

# ---------------- Screens ----------------
##############################
#                  SCREENS       #
##############################
class MenuScreen(Screen):
    def __init__(self, **kwargs):
        super().__init__(**kwargs)
        layout = BoxLayout(orientation='vertical', spacing=10, padding=20)

        # Items menu
        items_box = BoxLayout(orientation='horizontal', size_hint_y=None, height=50, spacing=10)
        btn_add_item = Button(text="Add Item")
        btn_add_item.bind(on_press=self.go_add_item)
        btn_view_items = Button(text="View Items")
        btn_view_items.bind(on_press=self.go_view_items)
        items_box.add_widget(btn_add_item)
        items_box.add_widget(btn_view_items)
        layout.add_widget(Label(text="Items", size_hint_y=None, height=30))
        layout.add_widget(items_box)

        # Orders menu
        orders_box = BoxLayout(orientation='horizontal', size_hint_y=None, height=50, spacing=10)
        btn_add_order = Button(text="Add Order")
        btn_add_order.bind(on_press=self.go_add_order)
        btn_view_orders = Button(text="View Orders")
        btn_view_orders.bind(on_press=self.go_view_orders)
        orders_box.add_widget(btn_add_order)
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

    # Navigation functions (all named, no lambdas)
    def go_add_item(self, instance): self.manager.current = "add_purchase"
    def go_view_items(self, instance): self.manager.current = "view_items"
    def go_add_order(self, instance): self.manager.current = "add_order"
    def go_view_orders(self, instance): self.manager.current = "view_orders"
    def go_outstanding_items(self, instance): self.manager.current = "out_items"
    def go_outstanding_orders(self, instance): self.manager.current = "out_orders"


# ---------------- Placeholder Add/ View Screens ----------------
##############################
#            ADD/VIEW ORDERS SCREENS       #
##############################

#
#<=====Add Order Screen ---->
#
class AddOrderScreen(Screen):
    def __init__(self, **kwargs):
        super().__init__(**kwargs)
        layout = BoxLayout(orientation='vertical', spacing=10, padding=20)

        # Fields
        self.supplier_input = TextInput(hint_text="Supplier")
        self.order_number_input = TextInput(hint_text="Order Number")
        self.project_input = TextInput(hint_text="Project")
        self.purchase_date_input = TextInput(hint_text="Purchase Date")
        self.postage_input = TextInput(hint_text="Postage")
        self.comments_input = TextInput(hint_text="Comments")

        # Add widgets to layout
        layout.add_widget(Label(text="Supplier"))
        layout.add_widget(self.supplier_input)
        layout.add_widget(Label(text="Order Number"))
        layout.add_widget(self.order_number_input)
        layout.add_widget(Label(text="Project"))
        layout.add_widget(self.project_input)
        layout.add_widget(Label(text="Purchase Date"))
        layout.add_widget(self.purchase_date_input)
        layout.add_widget(Label(text="Postage"))
        layout.add_widget(self.postage_input)
        layout.add_widget(Label(text="Comments"))
        layout.add_widget(self.comments_input)

        # Buttons
        btn_save = Button(text="Save Order", size_hint_y=None, height=50)
        btn_save.bind(on_press=self.save_order)
        btn_back = Button(text="Back to Menu", size_hint_y=None, height=50)
        btn_back.bind(on_press=self.go_menu)
        layout.add_widget(btn_save)
        layout.add_widget(btn_back)

        self.add_widget(layout)
# <----- get supplier ---->     

    def get_supplier_id(self, supplier_name):
        conn = sqlite3.connect(DB_FILE)
        c = conn.cursor()
        c.execute("SELECT supplier_id FROM suppliers WHERE name = ?", (supplier_name,))
        row = c.fetchone()
        if row:
            supplier_id = row[0]
        else:
        # Supplier doesn't exist, insert new
            c.execute("INSERT INTO suppliers (name) VALUES (?)", (supplier_name,))
            supplier_id = c.lastrowid
            conn.commit()
        conn.close()
        return supplier_id

    def save_order(self, instance):
        supplier_name = self.supplier_input.text.strip()
        order_number = self.order_number_input.text.strip()
        project = self.project_input.text.strip()
        purchase_date = self.purchase_date_input.text.strip()
        postage = self.postage_input.text.strip()
        comments = self.comments_input.text.strip()

        if supplier_name and order_number:
            supplier_id = self.get_supplier_id(supplier_name)

            conn = sqlite3.connect(DB_FILE)
            c = conn.cursor()
            c.execute(
                "INSERT INTO orders (supplier_id, order_number, project, purchase_date, postage, comments) VALUES (?, ?, ?, ?, ?, ?)",
                (supplier_id, order_number, project, purchase_date, float(postage) if postage else 0, comments)
            )
            conn.commit()
            conn.close()

        # Clear inputs
            self.supplier_input.text = ""
            self.order_number_input.text = ""
            self.project_input.text = ""
            self.purchase_date_input.text = ""
            self.postage_input.text = ""
            self.comments_input.text = ""

        # Optionally go back to menu
            self.manager.current = "menu"


    def go_menu(self, instance):
        self.manager.current = "menu"


###################################
#            view orders screen
###################################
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
        c.execute("SELECT id, order_number, project, purchase_date, seller, postage, comments FROM orders")
        rows = c.fetchall()
        conn.close()

        for r in rows:
            # Display order info
            order_info = f"{r[1]} | {r[2]} | {r[3]} | {r[4]} | {r[5]} | {r[6]}"
            self.grid.add_widget(Label(text=order_info, size_hint_y=None, height=40))

            # Modify button
            btn_mod = Button(text="Modify", size_hint_y=None, height=40)
            btn_mod.bind(on_press=self.named_modify_order(r[0]))
            self.grid.add_widget(btn_mod)

            # Delete button
            btn_del = Button(text="Delete", size_hint_y=None, height=40)
            btn_del.bind(on_press=self.named_delete_order(r[0]))
            self.grid.add_widget(btn_del)

    def named_modify_order(self, order_id):
        def _modify(instance):
            # Fetch order data
            conn = sqlite3.connect(DB_FILE)
            c = conn.cursor()
            c.execute("SELECT id, order_number, project, purchase_date, seller, postage, comments FROM orders WHERE id=?", (order_id,))
            order_row = c.fetchone()
            conn.close()

            # Switch to AddOrderScreen and populate fields
            add_screen = self.manager.get_screen("add_order")
            add_screen.order_number_input.text = str(order_row[1])
            add_screen.project_input.text = str(order_row[2])
            add_screen.purchase_date_input.text = str(order_row[3])
            add_screen.seller_input.text = str(order_row[4])
            add_screen.postage_input.text = str(order_row[5])
            add_screen.comments_input.text = str(order_row[6])
            add_screen.current_order_id = order_row[0]  # Track which order is being edited
            self.manager.current = "add_order"
        return _modify

    def named_delete_order(self, order_id):
        def _delete(instance):
            conn = sqlite3.connect(DB_FILE)
            c = conn.cursor()
            c.execute("DELETE FROM orders WHERE id=?", (order_id,))
            conn.commit()
            conn.close()
            self.refresh_orders()
        return _delete

    def go_menu(self, instance):
        self.manager.current = "menu"



#<---------- AddPurchasesScreen  ------------------>
##########################################
#            ADD PURCHASES SCREENS       #
##########################################
from kivy.uix.screenmanager import Screen
from kivy.uix.boxlayout import BoxLayout
from kivy.uix.label import Label
from kivy.uix.textinput import TextInput
from kivy.uix.button import Button

class AddPurchaseScreen(Screen):
    def __init__(self, **kwargs):
        super().__init__(**kwargs)
        self.layout = BoxLayout(orientation='vertical', padding=10, spacing=10)

        # Helper to add label + input in one horizontal row
        def add_row(label_text, hint_text):
            row = BoxLayout(orientation='horizontal', size_hint_y=None, height=30)
            label = Label(text=label_text, size_hint_x=0.2, halign='left', valign='middle')
            label.bind(size=label.setter('text_size'))
            input_field = TextInput(hint_text=hint_text, size_hint_x=0.8)
            row.add_widget(label)
            row.add_widget(input_field)
            self.layout.add_widget(row)
            return input_field

        self.name_input = add_row("Name:", "Enter item name")
        self.project_input = add_row("Project:", "Enter project")
        self.price_input = add_row("Price:", "Enter price")
        self.delivery_input = add_row("Delivery Date:", "YYYY-MM-DD")
        self.arrived_input = add_row("Arrived:", "Yes/No")
        self.seller_input = add_row("Seller:", "Enter seller name")
        self.purchase_date_input = add_row("Purchase Date:", "YYYY-MM-DD")
        self.comments_input = add_row("Comments:", "Any comments")
        self.item_ref_input = add_row("Item Ref:", "Enter item reference")
        self.link_input = add_row("Link:", "Enter link if any")
        self.order_id_input = add_row("Order ID:", "Enter order ID if any")

        # Save button
        self.save_button = Button(text="Save Purchase", size_hint=(1, 0.2))
        self.save_button.bind(on_press=self.save_purchase)
        self.layout.add_widget(self.save_button)

        self.add_widget(self.layout)

    def save_purchase(self, instance):
        # Placeholder for save functionality
        print("Saving purchase:")
        print("Name:", self.name_input.text)
        print("Project:", self.project_input.text)
        print("Price:", self.price_input.text)
        print("Delivery Date:", self.delivery_input.text)
        print("Arrived:", self.arrived_input.text)
        print("Seller:", self.seller_input.text)
        print("Purchase Date:", self.purchase_date_input.text)
        print("Comments:", self.comments_input.text)
        print("Item Ref:", self.item_ref_input.text)
        print("Link:", self.link_input.text)
        print("Order ID:", self.order_id_input.text)


######################################
#         View PURCHASES SCREEN     #
#####################################
#
#
class ViewPurchasesScreen(Screen):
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
        self.refresh_purchases()

    def refresh_purchases(self):
        self.grid.clear_widgets()
        conn = sqlite3.connect(DB_FILE)
        c = conn.cursor()
        # Match the columns exactly from your purchases table
        c.execute("""SELECT id, name, project, price, delivery_date, arrived, 
                     seller, purchase_date, comments, item_ref, link, order_id 
                     FROM purchases""")
        rows = c.fetchall()
        conn.close()

        for r in rows:
            # Show just key info to keep it tidy
            self.grid.add_widget(Label(text=f"{r[1]} - {r[2]}", size_hint_y=None, height=40))
            btn_mod = Button(text="Modify", size_hint_y=None, height=40)
            btn_mod.bind(on_press=self.make_modify_handler(r[0]))
            btn_del = Button(text="Delete", size_hint_y=None, height=40)
            btn_del.bind(on_press=self.make_delete_handler(r[0]))
            self.grid.add_widget(btn_mod)
            self.grid.add_widget(btn_del)

    def make_modify_handler(self, purchase_id):
        def _modify(instance):
            print(f"Modify purchase {purchase_id} (placeholder)")
            # Here you can later open your AddPurchaseScreen with data preloaded
        return _modify

    def make_delete_handler(self, purchase_id):
        def _delete(instance):
            conn = sqlite3.connect(DB_FILE)
            c = conn.cursor()
            c.execute("DELETE FROM purchases WHERE id=?", (purchase_id,))
            conn.commit()
            conn.close()
            self.refresh_purchases()
        return _delete

    def go_menu(self, instance):
        self.manager.current = "menu"


#############################
#             MAIN APP      #
#############################

class TrackerApp(App):
    def build(self):
        init_db()
        sm = ScreenManager()
        sm.add_widget(MenuScreen(name="menu"))
        sm.add_widget(AddOrderScreen(name="add_order"))
        sm.add_widget(ViewOrdersScreen(name="view_orders"))
        sm.add_widget(AddPurchaseScreen(name="add_purchase"))
        sm.add_widget(ViewPurchasesScreen(name="view_purchases"))
        return sm

if __name__ == "__main__":
    TrackerApp().run()
