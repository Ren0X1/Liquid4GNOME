# Screenshot of the real screen. Usage: screenshot.py OUTPUT.png
import sys,shutil,os
from gi.repository import Gio,GLib
b=Gio.bus_get_sync(Gio.BusType.SESSION); L=GLib.MainLoop()
def r(c,s,o,i,n,p):
    code,res=p.unpack(); print('response',code)
    if code==0:
        f=Gio.File.new_for_uri(res['uri']).get_path(); shutil.move(f,sys.argv[1])
    L.quit()
b.signal_subscribe('org.freedesktop.portal.Desktop','org.freedesktop.portal.Request','Response',None,None,0,r)
b.call_sync('org.freedesktop.portal.Desktop','/org/freedesktop/portal/desktop','org.freedesktop.portal.Screenshot','Screenshot',GLib.Variant('(sa{sv})',('',{'interactive':GLib.Variant('b',False)})),None,0,-1,None)
GLib.timeout_add_seconds(15,L.quit); L.run()
