# Dock favourites and enabled extensions, based on what this computer has
import subprocess,ast,os,json,glob,re
g=lambda *a:subprocess.run(['gsettings',*a],capture_output=True,text=True)
def lista(k):
    r=g('get','org.gnome.shell',k).stdout.strip().replace('@as ','')
    return ast.literal_eval(r) if r else []
def pon(k,v):
    # GNOME reloads the extensions on every write; two reloads at once turn the same one on twice
    if lista(k)!=v: g('set','org.gnome.shell',k,str(v))
H=os.path.expanduser('~')
D=[H+'/.local/share/applications','/usr/local/share/applications','/usr/share/applications','/var/lib/snapd/desktop/applications','/var/lib/flatpak/exports/share/applications',H+'/.local/share/flatpak/exports/share/applications']
hay=lambda x:any(os.path.exists(f'{d}/{x}') for d in D)
P=[['org.gnome.Nautilus.desktop','nemo.desktop'],['brave-browser.desktop','com.brave.Browser.desktop','firefox.desktop','firefox_firefox.desktop'],
 ['thunderbird_thunderbird.desktop','thunderbird.desktop','org.mozilla.Thunderbird.desktop'],['org.gnome.Calendar.desktop'],['org.gnome.Shotwell.desktop','shotwell.desktop','pix.desktop'],['vlc.desktop','org.videolan.VLC.desktop'],
 ['org.gnome.TextEditor.desktop','org.x.editor.desktop','xed.desktop'],['org.gnome.Terminal.desktop'],['mintinstall.desktop','org.gnome.Software.desktop','snap-store_snap-store.desktop'],['org.gnome.Settings.desktop']]
fav=[next((x for x in o if hay(x)),None) for o in P]; fav=[x for x in fav if x]
# whatever was already pinned stays, after ours
todos={x for o in P for x in o}
fav+=[x for x in lista('favorite-apps') if x not in todos and x not in fav and 'rhythmbox' not in x.lower() and hay(x)]
g('set','org.gnome.shell','favorite-apps',str(fav))
v=re.search(r'(\d+)',subprocess.run(['gnome-shell','--version'],capture_output=True,text=True).stdout); v=v.group(1) if v else ''
def meta(u):
    for b in (H+'/.local/share/gnome-shell/extensions/','/usr/share/gnome-shell/extensions/'):
        try: return json.load(open(b+u+'/metadata.json'))
        except Exception: pass
vale=lambda u:(m:=meta(u)) and v in [str(x).split('.')[0] for x in m.get('shell-version',[])]
N=['user-theme@gnome-shell-extensions.gcampax.github.com','date-menu-formatter@marcinjakubowski.github.com','dash2dock-lite@icedman.github.com','blur-my-shell@aunetx','logomenu@aryan_k','just-perfection-desktop@just-perfection','compiz-alike-magic-lamp-effect@hermes83.github.com','rounded-window-corners@fxgn','notch-mac@local']
ap=next((u for u in ('ubuntu-appindicators@ubuntu.com','appindicatorsupport@rgcjonas.gmail.com') if vale(u)),None)
N+=[ap] if ap else []
# icons on the desktop and selecting them with the mouse: GNOME has neither. Ubuntu brings it turned on
ding='ding@rastersoft.com'
if vale(ding):
    N.append(ding)
    if ding not in lista('enabled-extensions') and 'ubuntu' not in os.environ.get('XDG_CURRENT_DESKTOP','').lower():
        for k in ('show-home','show-trash','show-volumes'): g('set','org.gnome.shell.extensions.ding',k,'false')
si=[u for u in N if vale(u)]; no=[u for u in N if not vale(u)]
# other docks, panels and menus clash: only turned off when ours can load
choca=['ubuntu-dock@ubuntu.com','dash-to-dock@micxgx.gmail.com','dash-to-panel@jderose9.github.com','arcmenu@arcmenu.com','plank-reloaded','window-list@gnome-shell-extensions.gcampax.github.com','apps-menu@gnome-shell-extensions.gcampax.github.com','places-menu@gnome-shell-extensions.gcampax.github.com'] if 'dash2dock-lite@icedman.github.com' in si else []
otros=[u for u in lista('enabled-extensions') if u not in si and u not in no and u not in choca and not (ap and 'appindicator' in u)]
pon('disabled-extensions',sorted(set([u for u in lista('disabled-extensions') if u not in si]+[c for c in choca if meta(c)])))
pon('enabled-extensions',otros+si)
if g('get','org.gnome.shell','disable-user-extensions').stdout.strip()!='false': g('set','org.gnome.shell','disable-user-extensions','false')
print('GNOME',v,'| dock:',len(fav),'apps | extensions:',len(si)); [print('  NO VERSION FOR THIS GNOME:',u) for u in no]
