#!/bin/bash
# Reduced version for Cinnamon: themes, icons, fonts, terminal and wallpapers. NOT TESTED on a real Cinnamon
s() { if gsettings range "$1" "$2" >/dev/null 2>&1; then gsettings set "$@" || echo "FAILED: $*"; else echo "skipped (not on this system): $1 $2"; fi; }
I=org.cinnamon.desktop.interface; s $I gtk-theme MacTahoe-Dark; s $I icon-theme Cristal; s $I cursor-theme MacTahoe-dark-cursors; s $I font-name 'Inter 11'
s org.cinnamon.theme name MacTahoe-Dark; W=org.cinnamon.desktop.wm.preferences; s $W theme MacTahoe-Dark; s $W button-layout 'close,minimize,maximize:'; s $W titlebar-font 'Inter Semi-Bold 11'
s org.gnome.desktop.interface color-scheme prefer-dark; s org.x.apps.portal color-scheme prefer-dark; s org.gnome.desktop.interface monospace-font-name 'JetBrainsMono Nerd Font 11'
bash <(sed -n '1,/^s() /p; /^# Terminal: new profile/,/^s org.gnome.Terminal.Legacy.Settings/p' ~/.local/share/liquid4gnome/apply.sh); bash <(sed -n '1,/^s() /p; /^# Terminal$/,/^for v in Dark Light/p' ~/.local/share/liquid4gnome/glass.sh | sed '$d')
bash ~/.local/share/liquid4gnome/wallpapers.sh start
echo "DONE (Cinnamon). Dock: install plank and pick its MacTahoe-Dark theme. Glass: the BlurCinnamon@klangman extension from Cinnamon Spices. There is no notch for Cinnamon."
