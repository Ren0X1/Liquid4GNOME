#!/bin/bash
# User part (NO sudo). Backs up what was there. Undo: uninstall.sh
[ "$(id -u)" != 0 ] || { echo "Run it without sudo, as your normal user"; exit 1; }
Q=$(dirname "$(readlink -f "$0")"); C="${XDG_CONFIG_HOME:-$HOME/.config}"; E="$HOME/.local/share/liquid4gnome"; B="$E/backup"; X=.local/share/gnome-shell/extensions
for p in python3 gsettings dconf rsync xz; do command -v $p >/dev/null || { echo "STOPPED: $p is missing (sudo bash system.sh packages)"; exit 1; }; done
python3 -c "import gi;gi.require_version('GdkPixbuf','2.0');from gi.repository import GdkPixbuf" 2>/dev/null || { echo "STOPPED: python3-gi is missing (sudo bash system.sh packages)"; exit 1; }
# Themes, icons, fonts and extensions by other authors, packed in one file
F="${BUNDLE:-$Q/liquid4gnome-bundle.tar.xz}"; [ -f "$F" ] || { echo "STOPPED: $F is missing, clone the repository again"; exit 1; }
[ "$(sha256sum "$F" | cut -d' ' -f1)" = "$(cut -d' ' -f1 "$Q/bundle.sha256")" ] || { echo "STOPPED: $F is damaged or from another version; delete it and run this again"; exit 1; }
T=$(mktemp -d); trap 'rm -rf "$T"' EXIT; tar -xJf "$F" -C "$T" || exit 1
# 1. Backup of what was there (first run only, so it is never overwritten)
if [ ! -s "$B/dconf.ini" ]; then mkdir -p "$B"; dconf dump / > "$B/dconf.ini"; [ -s "$B/dconf.ini" ] || echo "[/]" > "$B/dconf.ini"
  for f in .zshrc .p10k.zsh .p10k-mac.zsh; do [ -e "$HOME/$f" ] && cp -a "$HOME/$f" "$B/"; done
  for d in gtk-3.0 gtk-4.0 fastfetch mimeapps.list; do [ -e "$C/$d" ] && cp -a "$C/$d" "$B/"; done; mkdir -p "$B/extensions"; getent passwd "$USER" | cut -d: -f7 > "$B/shell"; echo "Backup saved in $B"; fi
# 2. Files
V=$(gnome-shell --version 2>/dev/null | grep -oE '[0-9]+' | head -1)
vale() { python3 -I -c "import json,sys;sys.exit(sys.argv[2] not in [str(x).split('.')[0] for x in json.load(open(sys.argv[1]))['shell-version']])" "$1/metadata.json" "$V" 2>/dev/null; }
mkdir -p "$HOME/$X" "$C"
if [ -n "$V" ]; then cp -a "$Q/extensions/." "$T/extensions/"; for d in "$T/extensions"/*; do u=$(basename "$d"); o="$HOME/$X/$u"
  if ! vale "$d"; then vale "$o" && echo "extension $u: keeping the installed one" || echo "extension $u: NOT FOR GNOME $V, look for its matching version"; continue; fi
  [ -e "$o" ] && [ ! -e "$B/extensions/$u" ] && cp -a "$o" "$B/extensions/"; rsync -a --delete "$d/" "$o/"; done; fi
mkdir -p "$HOME/.themes" "$HOME/.local/share"/{icons,fonts,backgrounds/Liquid4GNOME} "$E" "$C/gtk-3.0" "$C/gtk-4.0" "$C/fastfetch"
rsync -a "$T/themes/" "$HOME/.themes/"; rsync -a "$T/icons/" "$HOME/.local/share/icons/"; rsync -a "$T/fonts/" "$HOME/.local/share/fonts/"; rsync -a "$T/gtk-4.0/" "$C/gtk-4.0/"
rsync -a "$Q/liquid/" "$E/"; chmod +x "$E"/*.sh; rsync -a --delete --include='*.jpg' --exclude='*' "$Q/wallpapers/" "$HOME/.local/share/backgrounds/Liquid4GNOME/"
cp "$Q/config/fastfetch.jsonc" "$C/fastfetch/config.jsonc"
if [ -d "$HOME/.oh-my-zsh" ]; then for d in plugins themes; do rsync -a --ignore-existing "$T/oh-my-zsh/custom/$d/" "$HOME/.oh-my-zsh/custom/$d/"; done; else rsync -a "$T/oh-my-zsh/" "$HOME/.oh-my-zsh/"; fi
cp "$Q/config/zshrc" "$HOME/.zshrc"; cp "$Q/config/p10k-base.zsh" "$HOME/.p10k.zsh"; cp "$Q/config/p10k-glass.zsh" "$HOME/.p10k-mac.zsh"
[ -e "$B/.zshrc" ] && ! cmp -s "$B/.zshrc" "$HOME/.zshrc" && echo "NOTE: you had your own .zshrc; it is in $B/.zshrc, bring over whatever you need"
fc-cache -f >/dev/null 2>&1; for i in MacTahoe MacTahoe-dark; do gtk-update-icon-cache -qf "$HOME/.local/share/icons/$i" 2>/dev/null; done
# 3. Logo and colour of this distro
python3 "$E/branding.py" || echo "FAILED: branding.py"
# 4. Folders pinned in Files, like in Windows
python3 -I - "$C/gtk-3.0/bookmarks" <<'P'
import sys,os,subprocess,pathlib
p=sys.argv[1]; h=os.path.expanduser('~'); n=[]
for k in ('DESKTOP','DOWNLOAD','DOCUMENTS','PICTURES','MUSIC','VIDEOS'):
    d=subprocess.run(['xdg-user-dir',k],capture_output=True,text=True).stdout.strip()
    if d and d.rstrip('/')!=h and os.path.isdir(d): n.append(pathlib.Path(d).as_uri())
v=[l.rstrip('\n') for l in open(p) if l.strip()] if os.path.exists(p) else []
open(p,'w').write('\n'.join(n+[l for l in v if l.split(' ')[0] not in n])+'\n'); print('pinned folders:',len(n))
P
bash "$E/vlc-default.sh"
command -v umu-run >/dev/null && bash "$E/proton.sh"
# Prism starts with the session, in the background (it writes this same file, but only after it is opened once)
A="$C/autostart/Prism.desktop"; if command -v prism >/dev/null && [ ! -e "$A" ]; then mkdir -p "$C/autostart"; printf '[Desktop Entry]\nType=Application\nName=Prism\nExec=/usr/bin/prism --background\nStartupNotify=false\nTerminal=false\n' > "$A"; fi
# 5. Desktop
if [ -n "$V" ]; then
  mkdir -p "$C/autostart"; printf '[Desktop Entry]\nType=Application\nName=Liquid4GNOME (once)\nExec=%s/first-login.sh\nNoDisplay=true\nOnlyShowIn=GNOME;\n' "$E" > "$C/autostart/liquid4gnome.desktop"
  # New extensions only load on the next login: nothing you can see now is turned off yet
  python3 -I - <<'P'
import subprocess,ast,os,re
g=lambda *a:subprocess.run(['gsettings',*a],capture_output=True,text=True).stdout.strip().replace('@as ','')
d=os.path.expanduser('~/.local/share/gnome-shell/extensions'); a=ast.literal_eval(g('get','org.gnome.shell','enabled-extensions') or '[]')
m=[u for u in ('user-theme@gnome-shell-extensions.gcampax.github.com','dash2dock-lite@icedman.github.com') if os.path.isdir(d+'/'+u) and u not in a]
g('set','org.gnome.shell','enabled-extensions',str(a+m)); g('set','org.gnome.shell','disable-user-extensions','false')
P
  bash "$E/wallpapers.sh" start || echo "FAILED: wallpapers"
  echo; echo "DONE. Now log out, log back into the GNOME session and give it 15 seconds. Then check $E/first-login.log"
else bash "$Q/cinnamon.sh"; fi
