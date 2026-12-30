#!/bin/bash
# Puts the desktop and the terminal back as they were before install.sh (NO sudo)
[ "$(id -u)" != 0 ] || { echo "Run it without sudo, as your normal user"; exit 1; }
E="$HOME/.local/share/liquid4gnome"; B="$E/backup"; C="${XDG_CONFIG_HOME:-$HOME/.config}"; [ -s "$B/dconf.ini" ] || { echo "No backup in $B: nothing to restore"; exit 1; }
"$E/wallpapers.sh" stop 2>/dev/null; rm -f "$C/systemd/user/liquid4gnome-wallpapers.service" "$C/autostart/liquid4gnome.desktop"
for d in /org/gnome/desktop/ /org/gnome/shell/ /org/gnome/terminal/ /org/gnome/mutter/ /org/cinnamon/; do
  python3 -I - "$B/dconf.ini" "$d" > "$E/restore.ini" <<'P'
import sys
d=sys.argv[2].strip('/'); on=False
for l in open(sys.argv[1]):
    if l.startswith('['):
        s=l.strip()[1:-1]; on = s==d or s.startswith(d+'/')
        if on: l='['+(s[len(d):].strip('/') or '/')+']\n'
    if on: sys.stdout.write(l)
P
  dconf reset -f "$d"; [ -s "$E/restore.ini" ] && dconf load "$d" < "$E/restore.ini"; done; rm -f "$E/restore.ini"
for f in .zshrc .p10k.zsh .p10k-mac.zsh; do rm -f "$HOME/$f"; [ -e "$B/$f" ] && cp -a "$B/$f" "$HOME/"; done
rm -f "$C"/gtk-4.0/{gtk.css,gtk-dark.css,gtk-Dark.css,gtk-Light.css} "$C/gtk-3.0/gtk.css" "$C/fastfetch/config.jsonc"; rm -rf "$C"/gtk-4.0/{assets,windows-assets}
for d in gtk-3.0 gtk-4.0 fastfetch mimeapps.list; do [ -e "$B/$d" ] && cp -aT "$B/$d" "$C/$d"; done
for d in "$B"/extensions/*; do [ -d "$d" ] && { rm -rf "$HOME/.local/share/gnome-shell/extensions/$(basename "$d")"; cp -a "$d" "$HOME/.local/share/gnome-shell/extensions/"; }; done
echo "Restored. Log out and back in. Themes, icons, fonts and wallpapers stay on disk, unused."
[ "$(getent passwd "$USER" | cut -d: -f7)" = "$(cat "$B/shell")" ] || echo "Your old shell was $(cat "$B/shell"): chsh -s $(cat "$B/shell")"
echo "Admin part: sudo bash system.sh undo-login undo-boot undo-dns"
