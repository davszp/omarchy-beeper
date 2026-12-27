# A stand-in for Beeper's tray icon: unread 0, 3, 12, 0, then gone.
import dbus, dbus.service, dbus.mainloop.glib
from gi.repository import GLib
dbus.mainloop.glib.DBusGMainLoop(set_as_default=True)
bus = dbus.SessionBus(); I = "org.kde.StatusNotifierItem"; tip = ["Beeper"]
class Item(dbus.service.Object):
    def props(self):
        return {"Id": "Beeper_status_icon_1", "Title": "", "Status": "Active", "Category": "ApplicationStatus", "IconName": "", "ItemIsMenu": False,
                "ToolTip": dbus.Struct(("", dbus.Array([], signature="(iiay)"), tip[0], ""), signature="sa(iiay)ss")}
    @dbus.service.method("org.freedesktop.DBus.Properties", in_signature="ss", out_signature="v")
    def Get(self, i, p): return self.props()[p]
    @dbus.service.method("org.freedesktop.DBus.Properties", in_signature="s", out_signature="a{sv}")
    def GetAll(self, i): return self.props()
    @dbus.service.signal(I)
    def NewToolTip(self): pass
item = Item(bus, "/StatusNotifierItem"); loop = GLib.MainLoop()
bus.get_object("org.kde.StatusNotifierWatcher", "/StatusNotifierWatcher").RegisterStatusNotifierItem(bus.get_unique_name(), dbus_interface="org.kde.StatusNotifierWatcher")
def step(text):
    tip[0] = text; item.NewToolTip(); return False
for at, text in ((1500, "Beeper [3]"), (3000, "Beeper [12]"), (4500, "Beeper")): GLib.timeout_add(at, step, text)
GLib.timeout_add(6000, loop.quit); loop.run()
