import sqlite3
from datetime import datetime
from kivy.app import App
from kivy.uix.screenmanager import ScreenManager, Screen
from kivy.uix.boxlayout import BoxLayout
from kivy.uix.gridlayout import GridLayout
from kivy.uix.button import Button
from kivy.uix.label import Label
from kivy.uix.textinput import TextInput
from kivy.uix.checkbox import CheckBox
from kivy.uix.scrollview import ScrollView
from kivy.uix.spinner import Spinner

DB = "purchases.db"

# ---------- SCREENS ----------

class MenuScreen(Screen):
    def __init__(self, app, **kwargs):
        super().__init__(**kwargs)
        self.app = app
        layout = BoxLayout(orientation='vertical', spacing=10, padding=10)
        add_btn = Button(text="Add Entry")
        add_btn.bind(on_press=self.go_add)
        view_btn = Button(text="View Entries")
        view_btn.bind(on_press=self.go_view)
        view_orders_btn = Button(text="View Orders")
        view_orders_btn.bind(on_press=self.go_view_orders)
        layout.add_widget(add_btn)
        layout.add_widget(view_btn)
        layout.add_widget(view_orders_btn)
        self.add_widget(layout)

    def go_add(self, instance):
        self.manager.current = "add"

    def go_view(self, instance):
        self.manager.current = "view"

    def go_view_orders(self, instance):
        self.manager.current = "view_orders"

class AddEntryScreen(Screen):
    def __init__(self, app, **kwargs):
        super().__init__(**kwargs)
        self.app = app
        self.layout = BoxLayout(orientation='vertical', padding=10, spacing=10)
        self.form_layout = GridLayout(cols=2, row_force_default=True, row_default_height=40, spacing=5)

        self.fields = {}
        labels = [
            "Item", "Project", "Purchase Date (dd/mm/yyyy)", "Price (£)", "Delivery Date", "Arrived",
            "Seller", "Comments", "Order Number", "Link"
        ]

        for label_text in labels:
            if label_text == "Arrived":
                self.form_layout.add_widget(Label(text=label_text, size_hint_x=0.2))
                self.fields[label_text] = CheckBox()
                self.form_layout.add_widget(self.fields[label_text])
            elif label_text == "Project":
                self.form_layout.add_widget(Label(text=label_text, size_hint_x=0.2))
                self.fields[label_text] = Spinner(text="Select", values=self.get_projects(), size_hint_x=0.8)
                self.form_layout.add_widget(self.fields[label_text])
            else:
                self.form_layout.add_widget(Label(text=label_text, size_hint_x=0.2))
                self.fields[label_text] = TextInput(multiline=False, size_hint_x=0.8)
                self.form_layout.add_widget(self.fields[label_text])

        self.layout.add_widget(self.form_layout)

        btn_layout = BoxLayout(size_hint_y=None, height=50, spacing=10)
        save_btn = Button(text="Save Entry")
        save_btn.bind(on_press=self.save_entry)
        back_btn = Button(text="Back")
        back_btn.bind(on_press=self.go_back)
        btn_layout.add_widget(save_btn)
        btn_layout.add_widget(back_btn)

        self.layout.add_widget(btn_layout)
        self.add_widget(self.layout)

    def get_projects(self):
        conn = sqlite3.connect(DB)
        c = conn.cursor()
        c.execute("SELECT name FROM projects")
        rows = [r[0] for r in c.fetchall()]
        conn.close()
        return rows if rows else ["Default"]

    def save_entry(self, instance):
        data = {key: (self.fields[key].active if isinstance(self.fields[key], CheckBox) else self.fields[key].text) for key in self.fields}
        # Convert purchase date
        pd = data.get("Purchase Date (dd/mm/yyyy)", "")
        if pd:
            try:
                pd_dt = datetime.strptime(pd, "%d/%m/%Y")
                pd_str = pd_dt.strftime("%Y/%m/%d")
            except ValueError:
                try:
                    pd_dt = datetime.strptime(pd + f"/{datetime.now().year}", "%d/%m/%Y")
                    pd_str = pd_dt.strftime("%Y/%m/%d")
                except:
                    pd_str = ""
        else:
            pd_str = ""

        conn = sqlite3.connect(DB)
        c = conn.cursor()
        c.execute("""
            INSERT INTO purchases (name, project, purchase_date, price, delivery_date, arrived, seller, comments, item_ref, link)
            VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)""",
                  (data["Item"], data["Project"], pd_str, data["Price (£)"], data["Delivery Date"], str(data["Arrived"]),
                   data["Seller"], data["Comments"], data["Order Number"], data["Link"]))
        conn.commit()
        conn.close()
        self.go_back(None)

    def go_back(self, instance):
        self.manager.current = "menu"

class ViewScreen(Screen):
    def __init__(self, app, **kwargs):
        super().__init__(**kwargs)
        self.app = app
        self.layout = BoxLayout(orientation='vertical', padding=10)
        self.scroll = ScrollView()
        self.grid = GridLayout(cols=1, spacing=5, size_hint_y=None)
        self.grid.bind(minimum_height=self.grid.setter('height'))
        self.scroll.add_widget(self.grid)
        self.layout.add_widget(self.scroll)
        back_btn = Button(text="Back", size_hint_y=None, height=50)
        back_btn.bind(on_press=self.go_back)
        self.layout.add_widget(back_btn)
        self.add_widget(self.layout)
        self.populate()

    def populate(self):
        self.grid.clear_widgets()
        conn = sqlite3.connect(DB)
        c = conn.cursor()
        c.execute("SELECT * FROM purchases")
        rows = c.fetchall()
        conn.close()
        for r in rows:
            arrived = "✓" if r[5] == "True" else ""
            text = f"{r[1]} | Project: {r[2]} | Price: £{r[3]:.2f} | Delivery: {r[4]} {arrived} | Seller: {r[6]} | Purchase: {r[7]} | Comments: {r[8]} | Order: {r[9]} | Link: {r[10]}"
            self.grid.add_widget(Label(text=text, size_hint_y=None, height=40))

    def go_back(self, instance):
        self.manager.current = "menu"

class ViewOrdersScreen(Screen):
    def __init__(self, app, **kwargs):
        super().__init__(**kwargs)
        self.app = app
        self.layout = BoxLayout(orientation='vertical', padding=10)
        self.scroll = ScrollView()
        self.grid = GridLayout(cols=1, spacing=5, size_hint_y=None)
        self.grid.bind(minimum_height=self.grid.setter('height'))
        self.scroll.add_widget(self.grid)
        self.layout.add_widget(self.scroll)
        back_btn = Button(text="Back", size_hint_y=None, height=50)
        back_btn.bind(on_press=self.go_back)
        self.layout.add_widget(back_btn)
        self.add_widget(self.layout)
        self.populate()

    def populate(self):
        self.grid.clear_widgets()
        conn = sqlite3.connect(DB)
        c = conn.cursor()
        c.execute("SELECT * FROM orders")
        rows = c.fetchall()
        conn.close()
        for o in rows:
            # Safe conversion of postage
            try:
                postage = float(o[5])
            except (ValueError, TypeError):
                postage = 0.0
            text = f"{o[1]} | Date: {o[3]} | Seller: {o[4]} | Postage: £{postage:.2f} | Comments: {o[6]}"
            self.grid.add_widget(Label(text=text, size_hint_y=None, height=40))

    def go_back(self, instance):
        self.manager.current = "menu"

# ---------- APP ----------

class TrackerApp(App):
    def build(self):
        sm = ScreenManager()
        sm.add_widget(MenuScreen(app=self, name="menu"))
        sm.add_widget(AddEntryScreen(app=self, name="add"))
        sm.add_widget(ViewScreen(app=self, name="view"))
        sm.add_widget(ViewOrdersScreen(app=self, name="view_orders"))
        return sm

if __name__ == "__main__":
    TrackerApp().run()
