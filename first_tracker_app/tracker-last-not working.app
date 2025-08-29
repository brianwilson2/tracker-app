import sqlite3
from kivy.app import App
from kivy.uix.screenmanager import ScreenManager, Screen
from kivy.uix.boxlayout import BoxLayout
from kivy.uix.button import Button
from kivy.uix.label import Label
from kivy.uix.textinput import TextInput
from kivy.uix.popup import Popup


# ---------- Database Setup ----------
def init_db():
    conn = sqlite3.connect("tracker.db")
    c = conn.cursor()
    c.execute("""
        CREATE TABLE IF NOT EXISTS purchases (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            name TEXT,
            project TEXT,
            price REAL,
            description TEXT
        )
    """)
    conn.commit()
    conn.close()


# ---------- Screens ----------
class MenuScreen(Screen):
    def __init__(self, app, **kwargs):
        super().__init__(**kwargs)
        self.app = app
        layout = BoxLayout(orientation="vertical", spacing=10, padding=20)

        layout.add_widget(Button(text="Add Purchase", on_press=lambda x: self.app.sm.current = "add"))
        layout.add_widget(Button(text="View Purchases", on_press=lambda x: self.app.sm.current = "view"))
        layout.add_widget(Button(text="Quit", on_press=lambda x: App.get_running_app().stop()))

        self.add_widget(layout)


class AddPurchaseScreen(Screen):
    def __init__(self, app, **kwargs):
        super().__init__(**kwargs)
        self.app = app
        layout = BoxLayout(orientation="vertical", spacing=10, padding=20)

        self.name = TextInput(hint_text="Name")
        self.project = TextInput(hint_text="Project")
        self.price = TextInput(hint_text="Price", input_filter="float")
        self.desc = TextInput(hint_text="Description")

        layout.add_widget(self.name)
        layout.add_widget(self.project)
        layout.add_widget(self.price)
        layout.add_widget(self.desc)

        save_btn = Button(text="Save Purchase")
        save_btn.bind(on_press=self.save_purchase)
        layout.add_widget(save_btn)

        back_btn = Button(text="Back to Menu")
        back_btn.bind(on_press=self.app.go_back)
        layout.add_widget(back_btn)

        self.add_widget(layout)

    def save_purchase(self, instance):
        name, project, price, desc = self.name.text, self.project.text, self.price.text, self.desc.text
        if not name or not project or not price:
            self.app.show_popup("Error", "Please fill in Name, Project, and Price.")
            return

        conn = sqlite3.connect("tracker.db")
        c = conn.cursor()
        c.execute("INSERT INTO purchases (name, project, price, description) VALUES (?, ?, ?, ?)",
                  (name, project, float(price), desc))
        conn.commit()
        conn.close()

        self.name.text = ""
        self.project.text = ""
        self.price.text = ""
        self.desc.text = ""

        self.app.show_popup("Success", "Purchase saved!")


class ViewPurchasesScreen(Screen):
    def __init__(self, app, **kwargs):
        super().__init__(**kwargs)
        self.app = app
        self.layout = BoxLayout(orientation="vertical", spacing=10, padding=20)
        self.label = Label(text="Purchases will be shown here")
        self.layout.add_widget(self.label)

        refresh_btn = Button(text="Refresh")
        refresh_btn.bind(on_press=self.refresh_purchases)
        self.layout.add_widget(refresh_btn)

        back_btn = Button(text="Back to Menu")
        back_btn.bind(on_press=self.app.go_back)
        self.layout.add_widget(back_btn)

        self.add_widget(self.layout)

    def refresh_purchases(self, instance):
        conn = sqlite3.connect("tracker.db")
        c = conn.cursor()
        c.execute("SELECT name, project, price, description FROM purchases")
        rows = c.fetchall()
        conn.close()

        if rows:
            text = "\n".join([f"{r[0]} - {r[1]} - £{r[2]:.2f} ({r[3]})" for r in rows])
        else:
            text = "No purchases found."
        self.label.text = text


# ---------- Main App ----------
class TrackerApp(App):
    def build(self):
        init_db()
        self.sm = ScreenManager()

        self.menu_screen = MenuScreen(self, name="menu")
        self.add_screen = AddPurchaseScreen(self, name="add")
        self.view_screen = ViewPurchasesScreen(self, name="view")

        self.sm.add_widget(self.menu_screen)
        self.sm.add_widget(self.add_screen)
        self.sm.add_widget(self.view_screen)

        return self.sm

    def go_back(self, instance):
        self.sm.current = "menu"

    def show_popup(self, title, message):
        content = BoxLayout(orientation="vertical", spacing=10, padding=10)
        content.add_widget(Label(text=message))
        close_btn = Button(text="Close")
        content.add_widget(close_btn)

        popup = Popup(title=title, content=content, size_hint=(0.6, 0.4), auto_dismiss=False)
        close_btn.bind(on_press=popup.dismiss)
        popup.open()


if __name__ == "__main__":
    TrackerApp().run()
