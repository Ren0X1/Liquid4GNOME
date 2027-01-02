#!/bin/bash
# Only the fixes, on a computer that already has Liquid4GNOME: top bar and notch, window styles, the look and motion of the dock, and icons.
# It does not touch your programs, wallpapers, terminal files or anything that needs sudo. Usage: git pull --ff-only && bash update.sh
[ "$(id -u)" != 0 ] || { echo "Run it without sudo"; exit 1; }
Q=$(dirname "$(readlink -f "$0")"); E="$HOME/.local/share/liquid4gnome"; N="$HOME/.local/share/gnome-shell/extensions/notch-mac@local"
[ -f "$E/brand.json" ] && [ -d "$N" ] || { echo "STOPPED: Liquid4GNOME is not installed here, use install.sh"; exit 1; }
B="$E/backup/update-$(date +%Y%m%d-%H%M%S)"; mkdir -p "$B" && cp -a "$N" "$B/" && for f in "$E"/*.sh "$E"/*.py "$E/icons/make.py"; do cp -a "$f" "$B/"; done || { echo "STOPPED: no backup"; exit 1; }
# Your own values (every how long the wallpaper changes) stay
V=$(grep -m1 -o 'EVERY=[^;]*' "$E/wallpapers.sh")
rsync -a "$Q/liquid/" "$E/" && rsync -a --delete "$Q/extensions/notch-mac@local/" "$N/" || { echo "FAILED: copying the files"; exit 1; }
rm -f "$E/dock-fix.py"; chmod +x "$E"/*.sh; [ -n "$V" ] && sed -i "0,/EVERY=[^;]*/s||$V|" "$E/wallpapers.sh"
bash "$E/glass.sh"
echo; echo "DONE. Log out and back in to see it. The previous files are in $B"
