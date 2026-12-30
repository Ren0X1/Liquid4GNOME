#!/bin/bash
# Hidden, isolated desktop to try the look without touching the real session. Usage: preview.sh OUTPUT_DIR (optional OUTPUT_DIR/steps.sh)
O=$1; T=$(mktemp -d); mkdir -p "$O" "$T/run" "$T/cfg" ; chmod 700 "$T/run"
cp -a ~/.config/gtk-4.0 ~/.config/gtk-3.0 "$T/cfg/" 2>/dev/null; mkdir -p "$T/cfg/dconf"; cp ~/.config/dconf/user "$T/cfg/dconf/"; cp ~/.config/user-dirs.dirs ~/.config/mimeapps.list "$T/cfg/" 2>/dev/null; cp -a ~/.config/fastfetch "$T/cfg/" 2>/dev/null
# The GTK 4 links can point at the real folder: here they use the copy
for f in gtk gtk-dark; do [ -L "$T/cfg/gtk-4.0/$f.css" ] && ln -sfn "$(basename "$(readlink "$T/cfg/gtk-4.0/$f.css")")" "$T/cfg/gtk-4.0/$f.css"; done
# Same mode as the real session: on Ubuntu "ubuntu", which also turns on its own extensions
[[ "$XDG_CURRENT_DESKTOP" = *ubuntu* ]] && export GNOME_SHELL_SESSION_MODE=ubuntu XDG_CURRENT_DESKTOP=ubuntu:GNOME || export XDG_CURRENT_DESKTOP=GNOME
export XDG_RUNTIME_DIR=$T/run XDG_CONFIG_HOME=$T/cfg XDG_SESSION_TYPE=wayland O T
unset WAYLAND_DISPLAY DISPLAY DBUS_SESSION_BUS_ADDRESS GNOME_TERMINAL_SCREEN GNOME_TERMINAL_SERVICE
timeout -k 5 ${LIMIT:-90} dbus-run-session -- bash -c '
[ -n "$NO_APPLY" ] || ~/.local/share/liquid4gnome/apply.sh > "$O/apply.log" 2>&1
gnome-shell --headless --unsafe-mode --virtual-monitor 1920x1080 --wayland-display preview > "$O/shell.log" 2>&1 & S=$!
export WAYLAND_DISPLAY=preview
shot() { gdbus call --session --dest org.gnome.Shell.Screenshot --object-path /org/gnome/Shell/Screenshot --method org.gnome.Shell.Screenshot.Screenshot false false "$O/$1.png" >> "$O/shot.log" 2>&1; }
ev() { gdbus call --session --dest org.gnome.Shell --object-path /org/gnome/Shell --method org.gnome.Shell.Eval "$1"; }
for i in $(seq 40); do gdbus call --session --dest org.gnome.Shell --object-path /org/gnome/Shell --method org.freedesktop.DBus.Peer.Ping >/dev/null 2>&1 && break; sleep 0.5; done
sleep 6
gnome-extensions list --details > "$O/ext.log" 2>&1
shot desktop
source "$O/steps.sh"
for p in $(grep -lsz "^XDG_RUNTIME_DIR=$T/run$" /proc/[0-9]*/environ | cut -d/ -f3); do [ $p = $$ ] || [ $p = $S ] || [ $p = $BASHPID ] || [ $p = $PPID ] || case "$(cat /proc/$p/comm 2>/dev/null)" in dbus-*|timeout|bash) ;; *) kill -9 $p 2>/dev/null;; esac; done; sleep .3; kill -9 $S; wait $S 2>/dev/null' > "$O/bus.log" 2>&1
for m in $(findmnt -rno TARGET | grep "^$T/"); do fusermount3 -uz "$m"; done
findmnt -rno TARGET | grep -q "^$T/" || rm -rf --one-file-system "$T"
