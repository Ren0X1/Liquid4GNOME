#!/bin/bash
# Keyboard and mouse lights that follow the wallpaper (needs OpenRGB, native or Flatpak, and its udev rules)
# lights.sh start | stop     start also leaves it running on every login
E=$(dirname "$(readlink -f "$0")"); U="${XDG_CONFIG_HOME:-$HOME/.config}/systemd/user"; F=org.openrgb.OpenRGB
case "$1" in
start) if command -v openrgb >/dev/null; then R="$(command -v openrgb)"; K=; elif flatpak info $F >/dev/null 2>&1; then R="/usr/bin/flatpak run --command=openrgb $F"; K="ExecStartPre=-/usr/bin/flatpak kill $F"; else echo "OpenRGB is not installed: flatpak install flathub $F"; exit 1; fi
  # pure Python, outside any venv: a new Python version does not break it
  if [ ! -d "$E/lights-lib/openrgb" ]; then T=$(mktemp -d); python3 -m venv "$T/v" && "$T/v/bin/pip" -q install --no-deps --target "$E/lights-lib" openrgb-python==0.3.8; rm -rf "$T"; [ -d "$E/lights-lib/openrgb" ] || { echo "FAILED: openrgb-python (is python3-venv installed?)"; exit 1; }; fi
  python3 -c 'import PIL,gi' || { echo "FAILED: install python3-pil and python3-gi"; exit 1; }
  mkdir -p "$U"; [ -e "$U/openrgb-server.service" ] || cat > "$U/openrgb-server.service" <<S
[Unit]
Description=OpenRGB server, no window
[Service]
$K
ExecStart=$R --server --noautoconnect
Restart=always
RestartSec=5
[Install]
WantedBy=default.target
S
  cat > "$U/liquid4gnome-lights.service" <<S
[Unit]
Description=Keyboard and mouse lights in the colour of the wallpaper
PartOf=graphical-session.target
After=graphical-session.target openrgb-server.service
Wants=openrgb-server.service
[Service]
ExecStart=/usr/bin/python3 $E/lights.py
Restart=always
RestartSec=5
Nice=5
[Install]
WantedBy=graphical-session.target
S
  systemctl --user daemon-reload; systemctl --user enable -q openrgb-server.service liquid4gnome-lights.service; systemctl --user start openrgb-server.service; systemctl --user restart liquid4gnome-lights.service; sleep 3
  systemctl --user is-active -q liquid4gnome-lights.service && echo "LIGHTS OK: they follow the wallpaper, also after a restart" || { echo "FAILED: journalctl --user -u liquid4gnome-lights"; exit 1; };;
stop) systemctl --user disable -q --now liquid4gnome-lights.service; echo "Lights stopped";;
*) sed -n '2,3p' "$0";;
esac
