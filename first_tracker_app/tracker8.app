import sqlite3
from datetime import date, timedelta
from kivy.app import App
from kivy.uix.screenmanager import ScreenManager, Screen
from kivy.uix.boxlayout import BoxLayout
from kivy.uix.label import Label
from kivy.uix.textinput import TextInput
from kivy.uix.button import Button
from kivy.uix.scrollview import ScrollView
from kivy.uix.gridlayout import GridLayout
from kivy.properties import ObjectProperty

DB_FILE = 'purchases.db'

# Ensure database and table exist
conn = sqlite3.connect(DB_FILE)
c = conn.cursor()
c.execute('''CREATE TABLE IF NOT EXISTS items (
                id INTEGER PRIMARY KEY,
                project TEXT,
                name TEXT,
                seller TEXT,
                cost REAL,
                ordered_date TEXT,
                due_date TEXT,
                order_number TEXT,
                arrived INTEGER DEFAULT 0
            )''')
conn.commit()
conn.close()

# Helper to parse UK-style dates
def parse_uk_date(s):
    try:
        parts = s.strip().split('-')
        if len(parts) == 2:  # dd-mm
            return date(date.today().year, int(parts[1]), int(parts[0]))
        elif len(parts) == 3:  # dd-mm-yyyy
            return date(int(parts[2]), int(parts[1]), int(parts[0]))
    except Exception:
        return None
    return None

class AddItemScreen(Screen):
    sm = ObjectProperty(None)

    def __init__(self, sm, **kwargs):
        super().__init__(**kwargs)
        self.sm = sm

        layout = BoxLayout(orientation='vertical', padding=10, spacing=5)

        # Input fields
        self.name_input = TextInput(hint_text='Item', multiline=False)
        self.project_input = TextInput(hint_text='Project', multiline=False)
        self.seller_input = TextInput(hint_text='Seller', multiline=False)
        self.cost_input = TextInput(hint_text='Cost', multiline=False, input_filter='float')
        self.ordered_input = TextInput(hint_text='Ordered Date (dd-mm or dd-mm-yyyy)', multiline=False, text=date.today().strftime("%d-%m-%Y"))
        self.due_input = TextInput(hint_text='Due Date (dd-mm or dd-mm-yyyy)', multiline=False)
        self.order_number_input = TextInput(hint_text='Order Number', multiline=False)
        self.arrived_input = TextInput(hint_text='Arrived (0/1)', multiline=False, text='0')

        for widget in [self.name_input, self.project_input, self.seller_input,
                       self.cost_input, self.ordered_input, self.due_input,
                       self.order_number_input, self.arrived_input]:
            layout.add_widget(widget)

        btn_layout = BoxLayout(size_hint_y=None, height=40, spacing=5)
        add_btn = Button(text='Save')
        back_btn = Button(text='Back')
        add_btn.bind(on_press=self.save)
        back_btn.bind(on_press=lambda x: setattr(self.sm, 'current', 'menu'))
        btn_layout.add_widget(add_btn)
        btn_layout.add_widget(back_btn)
        layout.add_widget(btn_layout)

        # Scrollable list
        self.scroll_layout = GridLayout(cols=1, spacing=5, size_hint_y=None)
        self.scroll_layout.bind(minimum_height=self.scroll_layout.setter('height'))
        scrollview = ScrollView(size_hint=(1, 1))
        scrollview.add_widget(self.scroll_layout)
        layout.add_widget(scrollview)

        self.add_widget(layout)
        self.refresh_items()

    def save(self, instance):
        if not self.name_input.text or not self.project_input.text:
            return  # simple validation

        conn = sqlite3.connect(DB_FILE)
        c = conn.cursor()
        c.execute('''INSERT INTO items (project,name,seller,cost,ordered_date,due_date,order_number,arrived)
                     VALUES (?,?,?,?,?,?,?,?)''',
                  (self.project_input.text.strip(),
                   self.name_input.text.strip(),
                   self.seller_input.text.strip(),
                   float(self.cost_input.text) if self.cost_input.text else 0.0,
                   self.ordered_input.text.strip(),
                   self.due_input.text.strip(),
                   self.order_number_input.text.strip(),
                   int(self.arrived_input.text) if self.arrived_input.text in ['0','1'] else 0))
        conn.commit()
        conn.close()
        self.refresh_items()

    def refresh_items(self):
        self.scroll_layout.clear_widgets()
        conn = sqlite3.connect(DB_FILE)
        c = conn.cursor()
        c.execute('SELECT project,name,seller,cost,ordered_date,due_date,order_number,arrived FROM items ORDER BY ordered_date DESC')
        rows = c.fetchall()
        conn.close()
        for row in rows:
            item_text = f"{row[1]} ({row[0]}) - {row[2]} - £{row[3]:.2f} - Ordered: {row[4]} - Due: {row[5]} - Order #: {row[6]} - {'Arrived' if row[7] else 'Pending'}"
            self.scroll_layout.add_widget(Label(text=item_text, size_hint_y=None, height=30))

class ViewItemsScreen(Screen):
    def __init__(self, sm, name, filter_func=None, **kwargs):
        super().__init__(name=name, **kwargs)
        self.sm = sm
        self.filter_func = filter_func
        layout = BoxLayout(orientation='vertical', padding=10, spacing=5)
        self.scroll_layout = GridLayout(cols=1, spacing=5, size_hint_y=None)
        self.scroll_layout.bind(minimum_height=self.scroll_layout.setter('height'))
        scrollview = ScrollView()
        scrollview.add_widget(self.scroll_layout)
        layout.add_widget(scrollview)
        back_btn = Button(text='Back', size_hint_y=None, height=40)
        back_btn.bind(on_press=lambda x: setattr(self.sm, 'current', 'menu'))
        layout.add_widget(back_btn)
        self.add_widget(layout)
        self.refresh_items()

    def refresh_items(self):
        self.scroll_layout.clear_widgets()
        conn = sqlite3.connect(DB_FILE)
        c = conn.cursor()
        c.execute('SELECT project,name,seller,cost,ordered_date,due_date,order_number,arrived FROM items ORDER BY ordered_date DESC')
        rows = c.fetchall()
        conn.close()
        if self.filter_func:
            rows = list(filter(self.filter_func, rows))
        for row in rows:
            item_text = f"{row[1]} ({row[0]}) - {row[2]} - £{row[3]:.2f} - Ordered: {row[4]} - Due: {row[5]} - Order #: {row[6]} - {'Arrived' if row[7] else 'Pending'}"
            self.scroll_layout.add_widget(Label(text=item_text, size_hint_y=None, height=30))

class MenuScreen(Screen):
    def __init__(self, sm, **kwargs):
        super().__init__(name='menu', **kwargs)
        layout = BoxLayout(orientation='vertical', padding=10, spacing=10)
        btn_add = Button(text='Add Item')
        btn_all = Button(text='View All Entries')
        btn_out = Button(text='Outstanding')
        btn_recent = Button(text='Recent Entries (30d)')

        btn_add.bind(on_press=lambda x: setattr(sm, 'current', 'add_item'))
        btn_all.bind(on_press=lambda x: setattr(sm, 'current', 'all_entries'))
        btn_out.bind(on_press=lambda x: setattr(sm, 'current', 'outstanding'))
        btn_recent.bind(on_press=lambda x: setattr(sm, 'current', 'recent_entries'))

        for btn in [btn_add, btn_all, btn_out, btn_recent]:
            layout.add_widget(btn)
        self.add_widget(layout)

class TrackerApp(App):
    def build(self):
        sm = ScreenManager()
        sm.add_widget(MenuScreen(sm))
        sm.add_widget(AddItemScreen(sm, name='add_item'))
        sm.add_widget(ViewItemsScreen(sm, name='all_entries'))
        sm.add_widget(ViewItemsScreen(sm, name='outstanding', filter_func=lambda r: r[7] == 0))
        sm.add_widget(ViewItemsScreen(sm, name='recent_entries',
            filter_func=lambda r: (d := parse_uk_date(r[4])) is not None and (date.today() - d) <= timedelta(days=30)
        ))
        return sm

if __name__ == '__main__':
    TrackerApp().run()
