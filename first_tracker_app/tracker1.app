from kivy.config import Config
Config.set('kivy', 'keyboard_mode', 'system')  # disables virtual keyboard popup

from kivy.app import App
from kivy.uix.boxlayout import BoxLayout
from kivy.uix.button import Button
from kivy.uix.textinput import TextInput
from kivy.uix.label import Label
from kivy.uix.scrollview import ScrollView
from kivy.uix.gridlayout import GridLayout
import sqlite3
from datetime import date, timedelta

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
                    arrived INTEGER DEFAULT 0
                )''')
    conn.commit()
    conn.close()

class ItemRow(BoxLayout):
    def __init__(self, item_id, project, name, cost, ordered_date, due_date, arrived, refresh_callback, **kwargs):
        super().__init__(orientation="horizontal", size_hint_y=None, height=40, **kwargs)
        self.item_id = item_id
        self.refresh_callback = refresh_callback

        self.add_widget(Label(text=project))
        self.add_widget(Label(text=name))
        self.add_widget(Label(text=f"£{cost:.2f}"))
        self.add_widget(Label(text=ordered_date or ""))
        self.add_widget(Label(text=due_date or ""))

        arrived_btn = Button(text="✓" if arrived else "✗", size_hint_x=0.15)
        arrived_btn.bind(on_press=self.toggle_arrived)
        self.add_widget(arrived_btn)

    def toggle_arrived(self, instance):
        conn = sqlite3.connect(DB_FILE)
        c = conn.cursor()
        c.execute("UPDATE items SET arrived = ? WHERE id = ?", (1 if instance.text == "✗" else 0, self.item_id))
        conn.commit()
        conn.close()
        self.refresh_callback()

class TrackerApp(App):
    def build(self):
        init_db()
        root = BoxLayout(orientation="vertical", padding=10, spacing=10)

        # Error label
        self.error_label = Label(text="", color=(1,0,0,1), size_hint_y=None, height=30)
        root.add_widget(self.error_label)

        # Top buttons for viewing entries
        btn_layout = BoxLayout(size_hint_y=None, height=50, spacing=5)
        all_btn = Button(text="View All Entries")
        month_btn = Button(text="View Last Month")
        all_btn.bind(on_press=lambda x: self.refresh_items())
        month_btn.bind(on_press=lambda x: self.refresh_items(last_month=True))
        btn_layout.add_widget(all_btn)
        btn_layout.add_widget(month_btn)
        root.add_widget(btn_layout)

        # Input fields stacked vertically
        input_layout = BoxLayout(orientation="vertical", size_hint_y=None, height=300, spacing=5)
        self.project_input = TextInput(hint_text="Project", multiline=False, size_hint_y=None, height=40)
        self.name_input = TextInput(hint_text="Item", multiline=False, size_hint_y=None, height=40)
        self.cost_input = TextInput(hint_text="Cost", multiline=False, input_filter="float", size_hint_y=None, height=40)
        self.ordered_input = TextInput(hint_text="Ordered Date (YYYY-MM-DD)", multiline=False, size_hint_y=None, height=40)
        self.due_input = TextInput(hint_text="Due Date (YYYY-MM-DD)", multiline=False, size_hint_y=None, height=40)
        add_btn = Button(text="Add Item", size_hint_y=None, height=50)
        add_btn.bind(on_press=self.add_item)

        for widget in [self.project_input, self.name_input, self.cost_input, self.ordered_input, self.due_input, add_btn]:
            input_layout.add_widget(widget)

        root.add_widget(input_layout)

        # Scrollable item list
        self.scroll = ScrollView()
        self.items_layout = GridLayout(cols=1, size_hint_y=None, spacing=5)
        self.items_layout.bind(minimum_height=self.items_layout.setter("height"))
        self.scroll.add_widget(self.items_layout)
        root.add_widget(self.scroll)

        self.refresh_items()
        return root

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
        try:
            project = self.project_input.text.strip()
            name = self.name_input.text.strip()
            cost = float(self.cost_input.text or 0)
            ordered_date = self.ordered_input.text.strip() or date.today().strftime("%Y-%m-%d")
            due_date = self.due_input.text.strip()

            if not project or not name:
                self.error_label.text = "Project and Item name are required"
                return
            else:
                self.error_label.text = ""

            conn = sqlite3.connect(DB_FILE)
            c = conn.cursor()
            c.execute("INSERT OR IGNORE INTO projects (name) VALUES (?)", (project,))
            c.execute(
                "INSERT INTO items (project, name, cost, ordered_date, due_date, arrived) VALUES (?, ?, ?, ?, ?, 0)",
                (project, name, cost, ordered_date, due_date)
            )
            conn.commit()
            conn.close()

            # Clear input fields
            self.project_input.text = ""
            self.name_input.text = ""
            self.cost_input.text = ""
            self.ordered_input.text = ""
            self.due_input.text = ""

            self.refresh_items()
        except Exception as e:
            self.error_label.text = f"Error adding item: {e}"

if __name__ == "__main__":
    TrackerApp().run()
