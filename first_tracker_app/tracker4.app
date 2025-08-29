from kivy.config import Config
Config.set('kivy', 'keyboard_mode', 'system')  # disables virtual keyboard popup

from kivy.app import App
from kivy.uix.boxlayout import BoxLayout
from kivy.uix.button import Button
from kivy.uix.textinput import TextInput
from kivy.uix.label import Label
from kivy.uix.scrollview import ScrollView
from kivy.uix.gridlayout import GridLayout
from kivy.uix.spinner import Spinner
from kivy.uix.screenmanager import ScreenManager, Screen
from kivy.uix.checkbox import CheckBox
import sqlite3
from datetime import date, datetime, timedelta

DB_FILE = "purchases.db"

def init_db():
    conn = sqlite3.connect(DB_FILE)
    c = conn.cursor()
    c.execute('''CREATE TABLE IF NOT EXISTS projects (
                    id INTEGER PRIMARY KEY,
                    name TEXT UNIQUE
                )''')
    c.execute('''CREATE TABLE IF NOT EXISTS items (
                    id INTEGER PRIMARY KEY,
                    project TEXT,
                    name TEXT,
                    cost REAL,
                    ordered_date TEXT,
                    due_date TEXT,
                    arrived INTEGER DEFAULT 0,
                    order_number TEXT
                )''')
    conn.commit()
    conn.close()

def parse_date(text):
    """Convert user input to YYYY-MM-DD. Accepts dd-mm, dd-mm-yy, dd-mm-yyyy, or empty (today)."""
    if not text.strip():
        return date.today().isoformat()
    parts = text.strip().split('-')
    today = date.today()
    try:
        if len(parts) == 2:  # dd-mm -> current year
            dt = date(today.year, int(parts[1]), int(parts[0]))
        elif len(parts) == 3:  # dd-mm-yy or dd-mm-yyyy
            day, month, year = map(int, parts)
            if year < 100:
                year += 2000
            dt = date(year, month, day)
        else:
            raise ValueError
        return dt.isoformat()
    except:
        return date.today().isoformat()

def format_uk_date(iso_text):
    if not iso_text:
        return ""
    try:
        dt = datetime.strptime(iso_text, "%Y-%m-%d")
        return dt.strftime("%d-%m-%Y")
    except:
        return iso_text

class ItemRow(BoxLayout):
    def __init__(self, item_id, project, name, cost, ordered_date, due_date, arrived, order_number, refresh_callback, **kwargs):
        super().__init__(orientation="horizontal", size_hint_y=None, height=40, **kwargs)
        self.item_id = item_id
        self.refresh_callback = refresh_callback

        self.add_widget(Label(text=project))
        self.add_widget(Label(text=name))
        self.add_widget(Label(text=f"£{cost:.2f}"))
        self.add_widget(Label(text=format_uk_date(ordered_date)))
        self.add_widget(Label(text=format_uk_date(due_date)))
        self.add_widget(Label(text=order_number if order_number else ""))

        self.received_cb = CheckBox(active=bool(arrived), size_hint_x=0.1)
        self.received_cb.bind(active=self.toggle_received)
        self.add_widget(self.received_cb)

    def toggle_received(self, instance, value):
        conn = sqlite3.connect(DB_FILE)
        c = conn.cursor()
        c.execute("UPDATE items SET arrived=? WHERE id=?", (1 if value else 0, self.item_id))
        conn.commit()
        conn.close()
        self.refresh_callback()

class MainScreen(Screen):
    def __init__(self, sm, **kwargs):
        super().__init__(**kwargs)
        self.sm = sm
        self.error_label = Label(text="", color=(1,0,0,1), size_hint_y=None, height=30)

        layout = BoxLayout(orientation="vertical", padding=10, spacing=10)
        layout.add_widget(self.error_label)

        # Top buttons
        btn_layout = BoxLayout(size_hint_y=None, height=50, spacing=5)
        all_btn = Button(text="View All Entries")
        month_btn = Button(text="View Last Month")
        add_proj_btn = Button(text="Add New Project")
        all_btn.bind(on_press=lambda x: self.refresh_items())
        month_btn.bind(on_press=lambda x: self.refresh_items(last_month=True))
        add_proj_btn.bind(on_press=lambda x: setattr(sm, 'current', 'add_project'))
        btn_layout.add_widget(all_btn)
        btn_layout.add_widget(month_btn)
        btn_layout.add_widget(add_proj_btn)
        layout.add_widget(btn_layout)

        # Input fields
        input_layout = BoxLayout(orientation="vertical", size_hint_y=None, height=320, spacing=5)
        self.project_spinner = Spinner(text="Select Project", size_hint_y=None, height=40)
        self.name_input = TextInput(hint_text="Item", multiline=False, size_hint_y=None, height=40)
        self.cost_input = TextInput(hint_text="Cost", multiline=False, input_filter="float", size_hint_y=None, height=40)
        self.ordered_input = TextInput(hint_text="Ordered Date (DD-MM or DD-MM-YYYY)", multiline=False, size_hint_y=None, height=40)
        self.due_input = TextInput(hint_text="Due Date (DD-MM or DD-MM-YYYY)", multiline=False, size_hint_y=None, height=40)
        self.order_input = TextInput(hint_text="Order Number (optional)", multiline=False, size_hint_y=None, height=40)
        add_btn = Button(text="Add Item", size_hint_y=None, height=50)
        add_btn.bind(on_press=self.add_item)

        for widget in [self.project_spinner, self.name_input, self.cost_input,
                       self.ordered_input, self.due_input, self.order_input, add_btn]:
            input_layout.add_widget(widget)
        layout.add_widget(input_layout)

        # Scrollable item list
        self.scroll = ScrollView()
        self.items_layout = GridLayout(cols=1, size_hint_y=None, spacing=5)
        self.items_layout.bind(minimum_height=self.items_layout.setter("height"))
        self.scroll.add_widget(self.items_layout)
        layout.add_widget(self.scroll)

        self.add_widget(layout)
        self.refresh_projects()
        self.refresh_items()

    def refresh_projects(self):
        conn = sqlite3.connect(DB_FILE)
        c = conn.cursor()
        c.execute("SELECT name FROM projects ORDER BY name")
        projects = [row[0] for row in c.fetchall()]
        conn.close()
        if projects:
            self.project_spinner.values = projects
            self.project_spinner.text = projects[0]
        else:
            self.project_spinner.text = "Select Project"

    def refresh_items(self, last_month=False):
        self.items_layout.clear_widgets()
        try:
            conn = sqlite3.connect(DB_FILE)
            c = conn.cursor()
            if last_month:
                month_ago = date.today() - timedelta(days=30)
                c.execute("SELECT * FROM items WHERE ordered_date >= ? ORDER BY id DESC", (month_ago.isoformat(),))
            else:
                c.execute("SELECT * FROM items ORDER BY id DESC")
            for row in c.fetchall():
                self.items_layout.add_widget(ItemRow(*row, refresh_callback=self.refresh_items))
            conn.close()
        except Exception as e:
            self.error_label.text = f"Error refreshing items: {e}"

    def add_item(self, instance):
        project = self.project_spinner.text
        name = self.name_input.text.strip()
        cost = float(self.cost_input.text or 0)
        ordered_date = parse_date(self.ordered_input.text)
        due_date = parse_date(self.due_input.text)
        order_number = self.order_input.text.strip()

        if project == "Select Project" or not name:
            self.error_label.text = "Project and Item name are required"
            return
        else:
            self.error_label.text = ""

        conn = sqlite3.connect(DB_FILE)
        c = conn.cursor()
        c.execute(
            "INSERT INTO items (project, name, cost, ordered_date, due_date, arrived, order_number) VALUES (?, ?, ?, ?, ?, 0, ?)",
            (project, name, cost, ordered_date, due_date, order_number)
        )
        conn.commit()
        conn.close()

        # Clear inputs
        self.name_input.text = ""
        self.cost_input.text = ""
        self.ordered_input.text = ""
        self.due_input.text = ""
        self.order_input.text = ""

        self.refresh_items()

class AddProjectScreen(Screen):
    def __init__(self, sm, main_screen, **kwargs):
        super().__init__(**kwargs)
        self.sm = sm
        self.main_screen = main_screen

        layout = BoxLayout(orientation="vertical", padding=10, spacing=10)
        self.error_label = Label(text="", color=(1,0,0,1), size_hint_y=None, height=30)
        layout.add_widget(self.error_label)

        self.name_input = TextInput(hint_text="Project Name", multiline=False, size_hint_y=None, height=40)
        layout.add_widget(self.name_input)

        btn_layout = BoxLayout(size_hint_y=None, height=50, spacing=5)
        add_btn = Button(text="Add Project")
        back_btn = Button(text="Back")
        add_btn.bind(on_press=self.add_project)
        back_btn.bind(on_press=lambda x: setattr(sm, 'current', 'main'))
        btn_layout.add_widget(add_btn)
        btn_layout.add_widget(back_btn)
        layout.add_widget(btn_layout)

        self.add_widget(layout)

    def add_project(self, instance):
        name = self.name_input.text.strip()
        if not name:
            self.error_label.text = "Project name required"
            return
        try:
            conn = sqlite3.connect(DB_FILE)
            c = conn.cursor()
            c.execute("INSERT OR IGNORE INTO projects (name) VALUES (?)", (name,))
            conn.commit()
            conn.close()
            self.name_input.text = ""
            self.error_label.text = "Added successfully"
            self.main_screen.refresh_projects()
        except Exception as e:
            self.error_label.text = f"Error: {e}"

class TrackerApp(App):
    def build(self):
        init_db()
        sm = ScreenManager()
        main_screen = MainScreen(sm, name='main')
        sm.add_widget(main_screen)
        sm.add_widget(AddProjectScreen(sm, main_screen, name='add_project'))
        return sm

if __name__ == "__main__":
    TrackerApp().run()
