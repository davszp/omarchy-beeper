import dbus,sys,time
# Click "Minimize to tray" in the menu of the tray icon owned by bus name argv[1].
b=dbus.SessionBus(); d=sys.argv[1]
o=b.get_object(d,"/StatusNotifierItem"); mp=dbus.Interface(o,"org.freedesktop.DBus.Properties").Get("org.kde.StatusNotifierItem","Menu")
m=dbus.Interface(b.get_object(d,mp),"com.canonical.dbusmenu")
_,l=m.GetLayout(0,-1,["label"])
for c in l[2]:
    if "inimize" in str(c[1].get("label","")): m.Event(c[0],"clicked",dbus.Int32(0),dbus.UInt32(0)); print("ok"); break
else: print("labels",[str(c[1].get("label")) for c in l[2]])
