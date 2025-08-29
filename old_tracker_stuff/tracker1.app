import sqlite3
from datetime import datetime
from kivy.app import App
from kivy.uix.screenmanager import ScreenManager, Screen
from kivy.uix.boxlayout import BoxLayout
from kivy.uix.label import Label
from kivy.uix.textinput import TextInput
from kivy.uix.button import Button
from kivy.uix.checkbox import CheckBox
from kivy.uix.scrollview import ScrollView
from kivy.uix.spinner import Spinner

DB = "purchases.db"

# --- DATABASE HELPERS ---
def get_projects():
    conn = sqlite3.connect(DB)
    c = conn.cursor()
    c.execute("SELECT name FROM projects")
    projects = [row[0] for row in c.fetchall()]
    conn.close()
    return projects

def save_purchase(data):
    conn = sqlite3.connect(DB)
    c = conn.cursor()
    # convert purchase_date & delivery_date to YYYY/MM/DD
    for key in ['purchase_date', 'delivery_date']:
        if data.get(key):
            parts = data[key].split('/')
            if len(parts) == 2:  # dd/mm -> add current year
                parts.append(str(datetime.now().year))
            day, month, year = [int(p) for p in parts]
            data[key] = f"{year:04d}/{month:02d}/{day:02d}"
    c.execute("""
        INSERT INTO purchases
        (name, project, purchase_date, seller, delivery_date, arrived, price, comments, item_ref, link, order_id)
        VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
    """, (
        data.get('name'),
        data.get('project'),
        data.get('purchase_date'),
        data.get('seller'),
        data.get('delivery_date'),
        data.get('arrived'),
        data.get('price'),
        data.get('comments'),
        data.get('item_ref'),
        data.get('link'),
        data.get('order_id')
    ))
    conn.commit()
    conn.close()

def get_purchases():
    conn = sqlite3.connect(DB)
    c = conn.cursor()
    c.execute("""
        SELECT p.id, p.name, p.project, p.price, p.purchase_date, p.seller,
               p.delivery_date, p.arrived, p.comments, p.item_ref, p.link, p.order_id
        FROM purchases p
        ORDER BY p.purchase_date DESC
    """)
    rows = c.fetchall()
    conn.close()
    return rows

# --- SCREENS ---
class MenuScreen(Screen):
    def __init__(self, **kwargs):
        super().__init__(**kwargs)
        layout = BoxLayout(orientation='vertical', spacing=10, padding=10)
        add_btn = Button(text="Add Entry", size_hint_y=None, height=50)
        add_btn.bind(on_press=self.go_add)
        view_btn = Button(text="View Entries", size_hint_y=None, height=50)
        view_btn.bind(on_press=self.go_view)
        layout.add_widget(add_btn)
        layout.add_widget(view_btn)
        self.add_widget(layout)

    def go_add(self, instance):
        self.manager.current = "add"

    def go_view(self, instance):
        self.manager.current = "view"

class AddScreen(Screen):
    def __init__(self, **kwargs):
        super().__init__(**kwargs)
        self.layout = BoxLayout(orientation='vertical', spacing=10, padding=10)
        self.scroll = ScrollView()
        self.form_layout = BoxLayout(orientation='vertical', spacing=5, size_hint_y=None)
        self.form_layout.bind(minimum_height=self.form_layout.setter('height'))

        # --- Fields ---
        self.fields = {}
        self.add_row("Item", "name")
        self.add_row("Project", "project", field_type="spinner", options=get_projects())
        self.add_row("Purchase Date", "purchase_date")
        self.add_row("Seller", "seller")
        self.add_row_delivery_arrived()
        self.add_row("Price (£)", "price")
        self.add_row("Comments", "comments")
        self.add_row("Order Number", "item_ref")
        self.add_row("Link", "link")

        self.scroll.add_widget(self.form_layout)
        self.layout.add_widget(self.scroll)

        save_btn = Button(text="Save Entry", size_hint_y=None, height=50)
        save_btn.bind(on_press=self.save_entry)
        back_btn = Button(text="Back", size_hint_y=None, height=50)
        back_btn.bind(on_press=self.go_back)
        self.layout.add_widget(save_btn)
        self.layout.add_widget(back_btn)
        self.add_widget(self.layout)

    def add_row(self, label_text, field_name, field_type="text", options=None):
        row = BoxLayout(orientation='horizontal', size_hint_y=None, height=40)
        lbl = Label(text=label_text, size_hint_x=0.20, font_size=14)
        if field_type == "text":
            inp = TextInput(size_hint_x=0.80)
        elif field_type == "spinner":
            inp = Spinner(text=options[0] if options else "", values=options or [], size_hint_x=0.80)
        row.add_widget(lbl)
        row.add_widget(inp)
        self.fields[field_name] = inp
        self.form_layout.add_widget(row)

    def add_row_delivery_arrived(self):
        row = BoxLayout(orientation='horizontal', size_hint_y=None, height=40)
        lbl = Label(text="Delivery Date", size_hint_x=0.20, font_size=14)
        inp = TextInput(size_hint_x=0.60)
        self.fields['delivery_date'] = inp
        arrived = CheckBox(size_hint_x=0.20)
        self.fields['arrived'] = arrived
        row.add_widget(lbl)
        row.add_widget(inp)
        row.add_widget(arrived)
        self.form_layout.add_widget(row)

    def save_entry(self, instance):
        data = {k: (v.text if isinstance(v, TextInput) else v.active) for k,v in self.fields.items()}
        # assign order_id to 1 for now (could enhance later)
        data['order_id'] = 1
        save_purchase(data)
        self.go_back(None)

    def go_back(self, instance):
        self.manager.current = "menu"

class ViewScreen(Screen):
    def __init__(self, **kwargs):
        super().__init__(**kwargs)
        self.layout = BoxLayout(orientation='vertical', spacing=10, padding=10)
        self.scroll = ScrollView()
        self.list_layout = BoxLayout(orientation='vertical', size_hint_y=None)
        self.list_layout.bind(minimum_height=self.list_layout.setter('height'))
        self.scroll.add_widget(self.list_layout)
        self.layout.add_widget(self.scroll)
        back_btn = Button(text="Back", size_hint_y=None, height=50)
        back_btn.bind(on_press=self.go_back)
        refresh_btn = Button(text="Refresh", size_hint_y=None, height=50)
        refresh_btn.bind(on_press=self.populate)
        self.layout.add_widget(refresh_btn)
        self.layout.add_widget(back_btn)
        self.add_widget(self.layout)
        self.populate()

    def populate(self, instance=None):
        self.list_layout.clear_widgets()
        purchases = get_purchases()
        for p in purchases:
            text = f"{p[1]} | {p[2]} | £{p[3]:.2f} | {p[4]} | {p[5]} | {p[6]} | Arrived: {p[7]} | {p[8]} | Order: {p[9]} | Link: {p[10]}"
            lbl = Label(text=text, size_hint_y=None, height=30)
            self.list_layout.add_widget(lbl)

    def go_back(self, instance):
        self.manager.current = "menu"

# --- APP ---
class TrackerApp(App):
    def build(self):
        sm = ScreenManager()
        sm.add_widget(MenuScreen(name="menu"))
        sm.add_widget(AddScreen(name="add"))
        sm.add_widget(ViewScreen(name="view"))
        return sm

if __name__ == "__main__":
    TrackerApp().run()
