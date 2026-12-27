import dbus,dbus.service,dbus.mainloop.glib,sys
from gi.repository import GLib
dbus.mainloop.glib.DBusGMainLoop(set_as_default=True)
b=dbus.SessionBus(); n=dbus.service.BusName("org.kde.StatusNotifierWatcher",b)
I="org.kde.StatusNotifierWatcher"; items=[]
class W(dbus.service.Object):
    @dbus.service.method(I,in_signature="s",sender_keyword="s")
    def RegisterStatusNotifierItem(self,x,s=None):
        items.append((s,x)); self.StatusNotifierItemRegistered(x)
    @dbus.service.method(I,in_signature="s")
    def RegisterStatusNotifierHost(self,x): pass
    @dbus.service.signal(I,signature="s")
    def StatusNotifierItemRegistered(self,x): pass
    @dbus.service.method("org.freedesktop.DBus.Properties",in_signature="ss",out_signature="v")
    def Get(self,i,p): return {"IsStatusNotifierHostRegistered":True,"ProtocolVersion":dbus.Int32(0),"RegisteredStatusNotifierItems":dbus.Array([a+b if b.startswith('/') else b for a,b in items],signature="s")}[p]
    @dbus.service.method("org.freedesktop.DBus.Properties",in_signature="s",out_signature="a{sv}")
    def GetAll(self,i): return {"IsStatusNotifierHostRegistered":True,"ProtocolVersion":dbus.Int32(0)}
W(b,"/StatusNotifierWatcher"); GLib.MainLoop().run()
