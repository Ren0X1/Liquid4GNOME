#!/bin/bash
# Applies the look to the current user. To undo it: uninstall.sh
s() { if gsettings range "$1" "$2" >/dev/null 2>&1; then gsettings set "$@" || echo "FAILED: $*"; else echo "skipped (not on this system): $1 $2"; fi; }
I=org.gnome.desktop.interface; F="file://$(ls "$HOME"/.local/share/backgrounds/Liquid4GNOME/*.jpg 2>/dev/null | head -1)"
s $I gtk-theme MacTahoe-Dark; s $I icon-theme MacTahoe-dark; s $I cursor-theme MacTahoe-dark-cursors; s $I cursor-size 24
s $I color-scheme prefer-dark; s $I accent-color blue
s $I font-name 'Inter 11'; s $I document-font-name 'Inter 11'; s $I monospace-font-name 'JetBrainsMono Nerd Font 11'
s $I font-antialiasing grayscale; s $I clock-show-weekday true; s $I enable-hot-corners false
W=org.gnome.desktop.wm.preferences; s $W button-layout 'close,minimize,maximize:'; s $W titlebar-font 'Inter Semi-Bold 11'
s org.gnome.mutter center-new-windows true
if ! systemctl --user is-active --quiet liquid4gnome-wallpapers.service; then
for b in org.gnome.desktop.background org.gnome.desktop.screensaver; do s $b picture-uri "$F"; s $b picture-options zoom; done
s org.gnome.desktop.background picture-uri-dark "$F"; fi
D=org.gnome.shell.extensions.dash-to-dock
s $D dock-position BOTTOM; s $D extend-height false; s $D dock-fixed true; s $D dash-max-icon-size 48; s $D icon-size-fixed false
s $D show-apps-at-top true; s $D show-show-apps-button true; s $D show-trash true; s $D show-mounts false; s $D always-center-icons true
s $D running-indicator-style DOTS; s $D click-action minimize-or-previews; s $D scroll-action do-nothing; s $D apply-custom-theme false
s $D custom-theme-shrink false; s $D transparency-mode DEFAULT; s $D animation-time 0.25; s $D disable-overview-on-startup true; s $D apply-glossy-effect false; s $D unity-backlit-items false
X=~/.local/share/gnome-shell/extensions
e() { local d=$1; shift; [ -d "$X/$d/schemas" ] || { echo "skipped (extension missing): $d"; return; }; if gsettings --schemadir "$X/$d/schemas" range "$1" "$2" >/dev/null 2>&1; then gsettings --schemadir "$X/$d/schemas" set "$@" || echo "FAILED: $*"; else echo "skipped (other version): $1 $2"; fi; }
B=org.gnome.shell.extensions.blur-my-shell
e blur-my-shell@aunetx $B.panel blur false; e blur-my-shell@aunetx $B.panel static-blur true
e blur-my-shell@aunetx $B.dash-to-dock blur true; e blur-my-shell@aunetx $B.dash-to-dock static-blur true
e blur-my-shell@aunetx $B.dash-to-dock override-background false; e blur-my-shell@aunetx $B.applications blur false
L=org.gnome.shell.extensions.logo-menu
e logomenu@aryan_k $L symbolic-icon true; e logomenu@aryan_k $L menu-button-icon-image 0; e logomenu@aryan_k $L menu-button-icon-size 18
e logomenu@aryan_k $L show-activities-button false; e logomenu@aryan_k $L show-power-options true; e logomenu@aryan_k $L show-lockscreen true
e logomenu@aryan_k $L menu-button-software-center "$(command -v mintinstall || command -v gnome-software || echo 'gtk-launch snap-store_snap-store')"; e logomenu@aryan_k $L menu-button-system-monitor 'gtk-launch net.nokyan.Resources'
J=org.gnome.shell.extensions.just-perfection
e just-perfection-desktop@just-perfection $J clock-menu-position 1; e just-perfection-desktop@just-perfection $J clock-menu-position-offset 20
e just-perfection-desktop@just-perfection $J activities-button false; e just-perfection-desktop@just-perfection $J startup-status 0
e just-perfection-desktop@just-perfection $J window-demands-attention-focus true
M=org.gnome.shell.extensions.date-menu-formatter; Y=date-menu-formatter@marcinjakubowski.github.com
e $Y $M pattern "EEE d MMM  HH:mm"; e $Y $M font-size 11
e user-theme@gnome-shell-extensions.gcampax.github.com org.gnome.shell.extensions.user-theme name MacTahoe-Dark
python3 -I ~/.local/share/liquid4gnome/dock.py
# Dock that magnifies under the pointer
z() { e dash2dock-lite@icedman.github.com org.gnome.shell.extensions.dash2dock-lite "$@"; }
z icon-size 0.2; z animation-magnify 0.5; z animation-spread 0.75; z animation-rise 0.25; z animation-fps 0
z edge-distance 1.0; z border-radius 5; z border-thickness 1; z border-color "(1.0, 1.0, 1.0, 0.22)"; z background-color "(0.12, 0.13, 0.17, 0.5)"
z blur-background true; z blur-resolution 2; z icon-spacing 0.5; z dock-padding 0.5; z icon-shadow false; z open-app-animation true
z lamp-app-animation true; z autohide-dash true; z apps-icon true; z apps-icon-front true; z trash-icon true; z mounted-icon false; z calendar-icon true; z running-indicator-style 1
# Terminal: new profile, the old one is kept
P=3ac05e00-26a0-4000-8000-0000000000ac; T=org.gnome.Terminal.Legacy.Profile:/org/gnome/terminal/legacy/profiles:/:$P/
L0=$(gsettings get org.gnome.Terminal.ProfilesList list); case "$L0" in *$P*) ;; *) s org.gnome.Terminal.ProfilesList list "${L0%]}, '$P']" ;; esac
s org.gnome.Terminal.ProfilesList default $P
s $T visible-name 'Liquid4GNOME'; s $T use-theme-colors false; s $T use-theme-transparency false
s $T background-color '#17181F'; s $T foreground-color '#F2F2F7'; s $T bold-color-same-as-fg true
s $T use-transparent-background true; s $T background-transparency-percent 7
s $T palette "['#2C2C2E', '#FF453A', '#32D74B', '#FFD60A', '#0A84FF', '#BF5AF2', '#64D2FF', '#D1D1D6', '#8E8E93', '#FF6961', '#5AE070', '#FFE14D', '#409CFF', '#DA8FFF', '#8FE0FF', '#FFFFFF']"
s $T use-system-font false; s $T font 'JetBrainsMono Nerd Font 12'; s $T cell-height-scale 1.1; s $T cursor-shape ibeam; s $T cursor-blink-mode on
s $T cursor-colors-set true; s $T cursor-background-color '#0A84FF'; s $T cursor-foreground-color '#FFFFFF'
s $T highlight-colors-set true; s $T highlight-background-color '#3F638B'; s $T highlight-foreground-color '#FFFFFF'
s $T default-size-columns 110; s $T default-size-rows 30; s $T scrollbar-policy never; s $T audible-bell false
s org.gnome.Terminal.Legacy.Settings default-show-menubar false; s org.gnome.Terminal.Legacy.Settings theme-variant dark; s org.gnome.Terminal.Legacy.Settings always-check-default-terminal false
# Rounded corners for the terminal only (the theme already rounds the rest)
R=org.gnome.shell.extensions.rounded-window-corners-reborn
e rounded-window-corners@fxgn $R whitelist true; e rounded-window-corners@fxgn $R blacklist "['gnome-terminal-server', 'org.gnome.Terminal', 'gnome-terminal']"
# Tweaks on top of the theme (applied again if the theme is reinstalled)
for v in Dark Light; do C=~/.themes/MacTahoe-$v/gnome-shell/gnome-shell.css; [ -f "$C" ] && ! grep -q 'liquid4gnome' "$C" && cat >> "$C" <<'CSS'

/* liquid4gnome: floating dock, away from the edge */
#dashtodockContainer.bottom #dash { margin-bottom: 10px !important; }
#dashtodockContainer.bottom #dash .dash-background { border-radius: 28px; box-shadow: inset 0 0 0 1px rgba(255, 255, 255, 0.18), 0 4px 14px rgba(0, 0, 0, 0.25); }
CSS
done
mkdir -p ~/.config/gtk-3.0; G=~/.config/gtk-3.0/gtk.css; grep -qs 'liquid4gnome' "$G" || cat >> "$G" <<'CSS'
/* liquid4gnome: padding around the terminal text */
terminal-window vte-terminal, vte-terminal { padding: 12px 16px; }
CSS
# Transparent top bar; the text shadow keeps it readable on bright wallpapers
for v in Dark Light; do C=~/.themes/MacTahoe-$v/gnome-shell/gnome-shell.css; [ -f "$C" ] || continue; sed -i '/liquid4gnome bar/,$d' "$C"; cat >> "$C" <<'CSS'

/* liquid4gnome bar */
#panel, #panel:overview { background-color: transparent !important; background-gradient-direction: none !important; box-shadow: none !important; border: none; height: 34px !important; }
#panel .panel-button { color: #ffffff; text-shadow: 0 1px 4px rgba(0, 0, 0, 0.75); }
#panel .panel-button .system-status-icon, #panel .panel-button StIcon { icon-shadow: 0 1px 4px rgba(0, 0, 0, 0.7); }
CSS
done
# Themed icons for snap apps
A=~/.local/share/applications; mkdir -p $A
for x in snap-store_snap-store:org.gnome.Software thunderbird_thunderbird:thunderbird firefox_firefox:firefox; do f=${x%%:*}; o=/var/lib/snapd/desktop/applications/$f.desktop
[ -f "$o" ] && [ ! -e "$A/$f.desktop" ] && sed "s|^Icon=.*|Icon=${x#*:}|" "$o" > "$A/$f.desktop"; done
# Fixes a harmless Logo Menu error that floods the journal
sed -i 's/return super.vfunc_event(event);/return Clutter.EVENT_PROPAGATE;/' "$X/logomenu@aryan_k/extension.js"
~/.local/share/liquid4gnome/glass.sh
echo "settings applied"
