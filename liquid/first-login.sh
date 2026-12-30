#!/bin/bash
# Runs once, on the first login after installing: turns on what only loads in a fresh session
sleep 4; ~/.local/share/liquid4gnome/apply.sh > ~/.local/share/liquid4gnome/first-login.log 2>&1; rm -f "${XDG_CONFIG_HOME:-$HOME/.config}/autostart/liquid4gnome.desktop"
