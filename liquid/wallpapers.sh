#!/bin/bash
# Wallpapers of Spain: a new one every 5 minutes, shuffled again on every login.
# wallpapers.sh start | stop | next | loop     (the liquid4gnome-wallpapers user service runs "loop")
D="$HOME/.local/share/backgrounds/Liquid4GNOME"; EVERY=${EVERY:-300}; E="${XDG_RUNTIME_DIR:-/tmp}/liquid4gnome-wallpapers"
U="${XDG_CONFIG_HOME:-$HOME/.config}/systemd/user"
hay() { gsettings range "$1" "$2" >/dev/null 2>&1; }
poner() { local u; u="file://$1"
  for x in "org.gnome.desktop.background picture-uri" "org.gnome.desktop.background picture-uri-dark" "org.gnome.desktop.screensaver picture-uri" "org.cinnamon.desktop.background picture-uri"; do
    set -- $x; hay "$1" "$2" && gsettings set "$1" "$2" "$u"; done
  for x in org.gnome.desktop.background org.gnome.desktop.screensaver org.cinnamon.desktop.background; do hay $x picture-options && gsettings set $x picture-options zoom; done; return 0; }
baraja() { find "$D" -maxdepth 1 -type f -name '*.jpg' | shuf --random-source=/dev/urandom; }
case "$1" in
loop) ult=""; trap : USR1
  while :; do mapfile -t L < <(baraja); [ ${#L[@]} -gt 0 ] || { echo "No wallpapers in $D"; exit 1; }
    # a new round never starts with the photo already on screen
    [ ${#L[@]} -gt 1 ] && [ "${L[0]}" = "$ult" ] && { L[0]=${L[-1]}; L[-1]=$ult; }
    for f in "${L[@]}"; do [ -f "$f" ] || continue; poner "$f"; ult=$f; echo "$f" > "$E"; sleep "$EVERY" & p=$!; wait $p || kill $p 2>/dev/null || true; done; done;;
next) systemctl --user kill --kill-whom=main -s USR1 liquid4gnome-wallpapers.service;;
stop) systemctl --user disable --now liquid4gnome-wallpapers.service;;
start) mkdir -p "$U"; cat > "$U/liquid4gnome-wallpapers.service" <<S
[Unit]
Description=Rotating wallpapers of Spain
PartOf=graphical-session.target
After=graphical-session.target
[Service]
ExecStart=/bin/bash %h/.local/share/liquid4gnome/wallpapers.sh loop
Restart=on-failure
RestartSec=10
Nice=10
[Install]
WantedBy=graphical-session.target
S
  systemctl --user daemon-reload; systemctl --user enable liquid4gnome-wallpapers.service; systemctl --user restart liquid4gnome-wallpapers.service;;
*) sed -n '2,3p' "$0"; [ -f "$E" ] && echo "Now: $(cat "$E")";;
esac
