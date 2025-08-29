import sqlite3
from datetime import date
from kivy.app import App
from kivy.uix.boxlayout import BoxLayout
from kivy.uix.button import Button
from kivy.uix.label import Label
from kivy.uix.textinput import TextInput
from kivy.uix.popup import Popup
from kivy.uix.checkbox import CheckBox
from kivy.uix.spinner import Spinner
from kivy.uix.screenmanager import ScreenManager, Screen
from kivy.uix.scrollview import ScrollView

DB_FILE = 'purchases.db'

# Ensure table exists
conn = sqlite3.connect(DB_FILE)
c = conn.cursor()
c.execute('''
CREATE TABLE IF NOT EXISTS items (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    project TEXT,
    name TEXT,
    cost REAL,
    ordered_date TEXT,
    due_date TEXT,
    arrived INTEGER DEFAULT 0,
    order_number TEXT
)
''')
conn.commit()
conn.close()


class ItemRow(BoxLayout):
    def __init__(self, item_data, refresh_callback, **kwargs):
        # compact row height
        super().__init__(orientation='horizontal', spacing=5, size_hint_y=None, height=40, **kwargs)
        self.item_id = item_data[0]
        self.refresh_callback = refresh_callback

        self.add_widget(Label(text=item_data[1], size_hint_x=0.15))
        self.add_widget(Label(text=item_data[2], size_hint_x=0.25))
        self.add_widget(Label(text=f"{item_data[3]:.2f}", size_hint_x=0.1))
        self.add_widget(Label(text=item_data[4], size_hint_x=0.15))
        self.add_widget(Label(text=item_data[5], size_hint_x=0.15))
        self.add_widget(Label(text=item_data[7] or '', size_hint_x=0.1))

        self.arrived_cb = CheckBox(active=bool(item_data[6]), size_hint_x=0.05)
        self.arrived_cb.bind(active=self.toggle_arrived)
        self.add_widget(self.arrived_cb)

        edit_btn = Button(text='Edit', size_hint_x=0.05)
        edit_btn.bind(on_press=lambda x: self.edit_item(item_data))
        self.add_widget(edit_btn)

    def toggle_arrived(self, checkbox, value):
        conn = sqlite3.connect(DB_FILE)
        c = conn.cursor()
        c.execute("UPDATE items SET arrived=? WHERE id=?", (int(value), self.item_id))
        conn.commit()
        conn.close()
        self.refresh_callback()

    def edit_item(self, item_data):
        popup = ItemPopup(item_data=item_data, refresh_callback=self.refresh_callback)
        popup.open()


class ItemPopup(Popup):
    def __init__(self, item_data=None, refresh_callback=None, **kwargs):
        super().__init__(**kwargs)
        self.title = 'Add / Edit Item'
        self.size_hint = (0.9, 0.7)
        self.refresh_callback = refresh_callback
        self.item_id = None

        layout = BoxLayout(orientation='vertical', spacing=5)

        # Project dropdown
        conn = sqlite3.connect(DB_FILE)
        c = conn.cursor()
        c.execute("SELECT DISTINCT project FROM items")
        projects = [row[0] for row in c.fetchall()]
        conn.close()

        self.project_input = Spinner(text=projects[0] if projects else '', values=projects)
        layout.add_widget(Label(text='Project'))
        layout.add_widget(self.project_input)

        self.name_input = TextInput(multiline=False)
        layout.add_widget(Label(text='Item Name'))
        layout.add_widget(self.name_input)

        self.cost_input = TextInput(multiline=False, input_filter='float')
        layout.add_widget(Label(text='Cost'))
        layout.add_widget(self.cost_input)

        self.ordered_input = TextInput(text=date.today().strftime('%d-%m-%Y'), multiline=False)
        layout.add_widget(Label(text='Ordered Date (dd-mm-yyyy)'))
        layout.add_widget(self.ordered_input)

        self.due_input = TextInput(text=date.today().strftime('%d-%m-%Y'), multiline=False)
        layout.add_widget(Label(text='Due Date (dd-mm-yyyy)'))
        layout.add_widget(self.due_input)

        self.order_number_input = TextInput(multiline=False)
        layout.add_widget(Label(text='Order Number (optional)'))
        layout.add_widget(self.order_number_input)

        self.arrived_cb = CheckBox()
        layout.add_widget(Label(text='Arrived?'))
        layout.add_widget(self.arrived_cb)

        btn_layout = BoxLayout(size_hint_y=0.2)
        save_btn = Button(text='Save')
        save_btn.bind(on_press=self.save_item)
        btn_layout.add_widget(save_btn)

        cancel_btn = Button(text='Cancel')
        cancel_btn.bind(on_press=lambda x: self.dismiss())
        btn_layout.add_widget(cancel_btn)

        layout.add_widget(btn_layout)
        self.content = layout

        # prefill if editing
        if item_data:
            self.item_id = item_data[0]
            self.project_input.text = item_data[1]
            self.name_input.text = item_data[2]
            self.cost_input.text = str(item_data[3])
            self.ordered_input.text = item_data[4]
            self.due_input.text = item_data[5]
            self.arrived_cb.active = bool(item_data[6])
            self.order_number_input.text = item_data[7] or ''

    def save_item(self, *args):
        project = self.project_input.text.strip()
        name = self.name_input.text.strip()
        cost = float(self.cost_input.text or 0)
        ordered_date = self.ordered_input.text.strip()
        due_date = self.due_input.text.strip()
        order_number = self.order_number_input.text.strip()
        arrived = int(self.arrived_cb.active)

        conn = sqlite3.connect(DB_FILE)
        c = conn.cursor()
        if self.item_id:  # update
            c.execute('''UPDATE items
                         SET project=?, name=?, cost=?, ordered_date=?, due_date=?, order_number=?, arrived=?
                         WHERE id=?''',
                      (project, name, cost, ordered_date, due_date, order_number, arrived, self.item_id))
        else:  # insert
            c.execute('''INSERT INTO items (project, name, cost, ordered_date, due_date, order_number, arrived)
                         VALUES (?, ?, ?, ?, ?, ?, ?)''',
                      (project, name, cost, ordered_date, due_date, order_number, arrived))
        conn.commit()
        conn.close()
        self.dismiss()
        if self.refresh_callback:
            self.refresh_callback()


class TrackerScreen(Screen):
    def __init__(self, **kwargs):
        super().__init__(**kwargs)
        self.layout = BoxLayout(orientation='vertical', spacing=5)
        self.add_widget(self.layout)

        add_btn = Button(text='Add Item', size_hint_y=None, height=40)
        add_btn.bind(on_press=lambda x: ItemPopup(refresh_callback=self.refresh_items).open())
        self.layout.add_widget(add_btn)

        # Scrollable area for items
        self.scroll = ScrollView(size_hint=(1, 1))
        self.items_box = BoxLayout(orientation='vertical', spacing=5, size_hint_y=None)
        self.items_box.bind(minimum_height=self.items_box.setter('height'))
        self.scroll.add_widget(self.items_box)
        self.layout.add_widget(self.scroll)

        self.refresh_items()

    def refresh_items(self):
        self.items_box.clear_widgets()
        conn = sqlite3.connect(DB_FILE)
        c = conn.cursor()
        c.execute("SELECT * FROM items ORDER BY ordered_date DESC")
        for row in c.fetchall():
            self.items_box.add_widget(ItemRow(row, refresh_callback=self.refresh_items))
        conn.close()


class TrackerApp(App):
    def build(self):
        sm = ScreenManager()
        sm.add_widget(TrackerScreen(name='main'))
        return sm


if __name__ == '__main__':
    TrackerApp().run()
