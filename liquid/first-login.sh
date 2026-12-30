#!/bin/bash
# Runs once, on the first login after installing: turns on what only loads in a fresh session
# Wait until GNOME has finished loading its extensions: changing the list halfway turns some on twice
for _ in $(seq 30); do sleep 1; a=$(gnome-extensions list --enabled 2>/dev/null | sort); [ -n "$a" ] && [ "$a" = "$(gnome-extensions list --active 2>/dev/null | sort)" ] && break; done; sleep 2
~/.local/share/liquid4gnome/apply.sh > ~/.local/share/liquid4gnome/first-login.log 2>&1; rm -f "${XDG_CONFIG_HOME:-$HOME/.config}/autostart/liquid4gnome.desktop"
