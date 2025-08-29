# tracker.app
import sqlite3
from datetime import datetime
from kivy.app import App
from kivy.uix.screenmanager import ScreenManager, Screen
from kivy.uix.boxlayout import BoxLayout
from kivy.uix.gridlayout import GridLayout
from kivy.uix.scrollview import ScrollView
from kivy.uix.label import Label
from kivy.uix.textinput import TextInput
from kivy.uix.button import Button
from kivy.uix.checkbox import CheckBox
from kivy.uix.spinner import Spinner

DB = "purchases.db"

# --- Utilities ---
def format_price(value):
    if value is None or value == "":
        return ""
    return f"£{float(value):.2f}"

def parse_date_uk(date_str):
    if not date_str:
        return ""
    parts = date_str.split("/")
    if len(parts) == 2:
        day, month = parts
        year = datetime.now().year
    elif len(parts) == 3:
        day, month, year = parts
    else:
        return ""
    return f"{int(year):04d}-{int(month):02d}-{int(day):02d}"

def format_date_uk(date_str):
    if not date_str:
        return ""
    try:
        dt = datetime.strptime(date_str, "%Y-%m-%d")
        return dt.strftime("%d/%m/%Y")
    except:
        return date_str

# --- Screens ---
class MenuScreen(Screen):
    def __init__(self, **kwargs):
        super().__init__(**kwargs)
        layout = BoxLayout(orientation="vertical", spacing=10, padding=20)
        layout.add_widget(Button(text="Add Entry", on_press=self.go_add))
        layout.add_widget(Button(text="View Entries", on_press=self.go_view))
        layout.add_widget(Button(text="Modify Entries", on_press=self.go_view))
        self.add_widget(layout)

    def go_add(self, instance):
        self.manager.current = "add"

    def go_view(self, instance):
        self.manager.current = "view"

class AddEntryScreen(Screen):
    def __init__(self, **kwargs):
        super().__init__(**kwargs)
        self.layout = GridLayout(cols=2, spacing=10, padding=20, size_hint_y=None)
        self.layout.bind(minimum_height=self.layout.setter('height'))

        self.fields = {}

        # Load projects from DB
        conn = sqlite3.connect(DB)
        c = conn.cursor()
        c.execute("SELECT name FROM projects ORDER BY name")
        projects = [row[0] for row in c.fetchall()]
        conn.close()
        if not projects:
            projects = ["Default Project"]

        # Define fields in order
        labels = ["Item", "Project", "Purchase Date", "Seller", 
                  "Delivery Date + Arrived", "Comments", "Price", "Order Number", "Link"]

        for label_text in labels:
            if label_text == "Delivery Date + Arrived":
                lbl = Label(
                    text="Delivery Date", size_hint_y=None, height=25, size_hint_x=0.20,
                    halign="left", valign="middle"
                )
                lbl.bind(size=lbl.setter('text_size'))
                self.layout.add_widget(lbl)

                delivery_layout = BoxLayout(size_hint_y=None, height=50)
                delivery_input = TextInput(size_hint_x=0.7, multiline=False, font_size=18)
                arrived_checkbox = CheckBox(size_hint_x=0.3)
                delivery_layout.add_widget(delivery_input)
                delivery_layout.add_widget(arrived_checkbox)
                self.layout.add_widget(delivery_layout)
                self.fields["Delivery Date"] = delivery_input
                self.fields["Arrived"] = arrived_checkbox

            else:
                lbl = Label(
                    text=label_text, size_hint_y=None, height=25, size_hint_x=0.20,
                    halign="left", valign="middle"
                )
                lbl.bind(size=lbl.setter('text_size'))
                self.layout.add_widget(lbl)

                if label_text == "Project":
                    spinner = Spinner(
                        text=projects[0],
                        values=projects,
                        size_hint_y=None, height=50,
                        size_hint_x=0.80
                    )
                    self.fields[label_text] = spinner
                    self.layout.add_widget(spinner)
                elif label_text == "Arrived":
                    checkbox = CheckBox(size_hint_y=None, height=50, size_hint_x=0.80)
                    self.fields[label_text] = checkbox
                    self.layout.add_widget(checkbox)
                else:
                    ti = TextInput(
                        multiline=False,
                        size_hint_y=None, height=50, font_size=18,
                        size_hint_x=0.80
                    )
                    self.fields[label_text] = ti
                    self.layout.add_widget(ti)

        scroll = ScrollView(size_hint=(1, 1))
        scroll.add_widget(self.layout)

        save_btn = Button(text="Save Entry", size_hint_y=None, height=40)
        save_btn.bind(on_press=self.save_entry)

        back_btn = Button(text="Back", size_hint_y=None, height=40)
        back_btn.bind(on_press=self.go_back)

        main_layout = BoxLayout(orientation="vertical")
        main_layout.add_widget(scroll)
        main_layout.add_widget(save_btn)
        main_layout.add_widget(back_btn)
        self.add_widget(main_layout)

    def save_entry(self, instance):
        # Placeholder: we will link to orders in the next step
        conn = sqlite3.connect(DB)
        c = conn.cursor()
        name = self.fields["Item"].text.strip()
        project = self.fields["Project"].text.strip()
        purchase_date = parse_date_uk(self.fields["Purchase Date"].text.strip())
        seller = self.fields["Seller"].text.strip()
        delivery_date = parse_date_uk(self.fields["Delivery Date"].text.strip())
        arrived = 1 if self.fields["Arrived"].active else 0
        comments = self.fields["Comments"].text.strip()
        price = self.fields["Price"].text.strip().replace("£", "")
        order_number = self.fields["Order Number"].text.strip()
        link = self.fields["Link"].text.strip()

        if not name or not project:
            print("Item and Project are required.")
            return

        # For now insert directly into purchases table
        c.execute("""INSERT INTO purchases 
            (name, project, purchase_date, seller, delivery_date, arrived, comments, price, order_number, link)
            VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)""",
                  (name, project, purchase_date, seller, delivery_date, arrived, comments, price, order_number, link))
        conn.commit()
        conn.close()
        print(f"Saved: {name} ({project})")

        # Clear form
        for f in self.fields.values():
            if isinstance(f, TextInput):
                f.text = ""
            elif isinstance(f, CheckBox):
                f.active = False
            elif isinstance(f, Spinner):
                f.text = f.values[0]

    def go_back(self, instance):
        self.manager.current = "menu"

class ViewEntriesScreen(Screen):
    def __init__(self, **kwargs):
        super().__init__(**kwargs)
        self.layout = GridLayout(cols=1, spacing=10, padding=20, size_hint_y=None)
        self.layout.bind(minimum_height=self.layout.setter('height'))
        self.scroll = ScrollView()
        self.scroll.add_widget(self.layout)

        back_btn = Button(text="Back", size_hint_y=None, height=40)
        back_btn.bind(on_press=self.go_back)

        main_layout = BoxLayout(orientation="vertical")
        main_layout.add_widget(self.scroll)
        main_layout.add_widget(back_btn)
        self.add_widget(main_layout)

        self.refresh_entries()

    def refresh_entries(self):
        self.layout.clear_widgets()
        conn = sqlite3.connect(DB)
        c = conn.cursor()
        c.execute("SELECT name, project, purchase_date, seller, delivery_date, arrived, comments, price, order_number, link FROM purchases ORDER BY id DESC")
        rows = c.fetchall()
        conn.close()

        for row in rows:
            name, project, purchase_date, seller, delivery_date, arrived, comments, price, order_number, link = row
            entry_text = f"[b]{name}[/b] ({project})\nPurchased: {format_date_uk(purchase_date)}, Seller: {seller}, Delivery: {format_date_uk(delivery_date)}, Arrived: {'Yes' if arrived else 'No'}, Price: {format_price(price)}, Order#: {order_number}, Link: {link}\nComments: {comments}"
            lbl = Label(text=entry_text, markup=True, size_hint_y=None)
            lbl.height = max(60, lbl.texture_size[1]+20)
            self.layout.add_widget(lbl)

    def go_back(self, instance):
        self.manager.current = "menu"

# --- App ---
class TrackerApp(App):
    def build(self):
        sm = ScreenManager()
        sm.add_widget(MenuScreen(name="menu"))
        sm.add_widget(AddEntryScreen(name="add"))
        sm.add_widget(ViewEntriesScreen(name="view"))
        return sm

if __name__ == "__main__":
    TrackerApp().run()
