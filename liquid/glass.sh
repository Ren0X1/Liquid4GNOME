#!/bin/bash
# Liquid Glass materials and distro logo. Called at the end of apply.sh
s() { if gsettings range "$1" "$2" >/dev/null 2>&1; then gsettings set "$@" || echo "FAILED: $*"; else echo "skipped (not on this system): $1 $2"; fi; }
X=~/.local/share/gnome-shell/extensions
e() { local d=$1; shift; [ -d "$X/$d/schemas" ] || { echo "skipped (extension missing): $d"; return; }; if gsettings --schemadir "$X/$d/schemas" range "$1" "$2" >/dev/null 2>&1; then gsettings --schemadir "$X/$d/schemas" set "$@" || echo "FAILED: $*"; else echo "skipped (other version): $1 $2"; fi; }
B=org.gnome.shell.extensions.blur-my-shell; b() { local c=$1; shift; e blur-my-shell@aunetx $B${c:+.$c} "$@"; }
[ -f ~/.local/share/icons/Cristal/index.theme ] && s org.gnome.desktop.interface icon-theme Cristal
s org.gnome.desktop.interface monospace-font-name 'JetBrainsMono Nerd Font 11'
python3 ~/.local/share/liquid4gnome/branding.py
# Materials: refracting glass for menus, soft blur for windows
[ -d "$X/blur-my-shell@aunetx/schemas" ] && b '' pipelines "$(python3 -I - "$(gsettings --schemadir $X/blur-my-shell@aunetx/schemas get $B pipelines)" <<'P'
import re,sys
t=sys.argv[1]
menu="'pipeline_cristal': {'name': <'Glass'>, 'effects': <[<{'type': <'refraction'>, 'id': <'effect_cristal'>, 'params': <{'blur_radius': <30.0>, 'strength': <1.0>, 'tint': <0.64>, 'tint_color': <(0.05, 0.06, 0.08, 1.0)>, 'edge_size': <28.0>, 'gloss': <1.0>, 'specular_strength': <0.6>, 'edge_glow': <0.8>, 'edge_shadow': <0.35>, 'shadow': <0.22>, 'rgb_fringing': <0.12>}>}>]>}"
menucl="'pipeline_cristal_claro': {'name': <'Glass, light'>, 'effects': <[<{'type': <'refraction'>, 'id': <'effect_cristal_claro'>, 'params': <{'blur_radius': <30.0>, 'strength': <1.0>, 'tint': <0.68>, 'tint_color': <(0.97, 0.97, 0.99, 1.0)>, 'edge_size': <28.0>, 'gloss': <1.0>, 'specular_strength': <0.6>, 'edge_glow': <0.8>, 'edge_shadow': <0.35>, 'shadow': <0.22>, 'rgb_fringing': <0.12>}>}>]>}"
vent="'pipeline_cristal_ventana': {'name': <'Glass windows'>, 'effects': <[<{'type': <'dual_kawase_blur'>, 'id': <'effect_cristal_ventana'>, 'params': <{'unscaled_radius': <45>, 'brightness': <0.55>}>}>]>}"
clara="'pipeline_gota_clara': {'name': <'Dock, light'>, 'effects': <[<{'type': <'refraction'>, 'id': <'effect_gota_clara'>, 'params': <{'blur_radius': <3.0>, 'strength': <1.0>, 'edge_size': <30.0>, 'tint': <0.07>, 'tint_color': <(1.0, 1.0, 1.0, 1.0)>, 'gloss': <1.0>, 'specular_strength': <0.45>, 'edge_shadow': <0.5>, 'shadow': <0.3>, 'rgb_fringing': <0.16>}>}>]>}"
oscura="'pipeline_gota_oscura': {'name': <'Dock, dark'>, 'effects': <[<{'type': <'refraction'>, 'id': <'effect_gota_oscura'>, 'params': <{'blur_radius': <4.0>, 'strength': <1.0>, 'edge_size': <30.0>, 'tint': <0.34>, 'tint_color': <(0.05, 0.06, 0.08, 1.0)>, 'gloss': <1.0>, 'specular_strength': <0.6>, 'edge_glow': <0.8>, 'edge_shadow': <0.35>, 'shadow': <0.2>, 'rgb_fringing': <0.12>}>}>]>}"
bloq="'pipeline_cristal_bloqueo': {'name': <'Glass lock screen'>, 'effects': <[<{'type': <'dual_kawase_blur'>, 'id': <'effect_cristal_bloqueo'>, 'params': <{'unscaled_radius': <4>, 'brightness': <0.82>}>}>]>}"
def quitar(t,k):
    a=t.find(k+':')
    if a<0: return t
    b=t.index('{',a); n=0
    for c in range(b,len(t)):
        n+=(t[c]=='{')-(t[c]=='}')
        if n==0: break
    return re.sub(r',\s*,',',',t[:a]+t[c+1:]).replace('{, ','{').replace(', }','}')
for n,p in (("'pipeline_cristal'",menu),("'pipeline_cristal_claro'",menucl),("'pipeline_cristal_ventana'",vent),("'pipeline_cristal_bloqueo'",bloq),("'pipeline_gota_clara'",clara),("'pipeline_gota_oscura'",oscura)):
    t=quitar(t,n).rstrip()[:-1]+', '+p+'}'
print(t)
P
)"
b popup pipeline-auto-mode true; b popup pipeline-dark pipeline_cristal; b popup pipeline-light pipeline_cristal_claro
# Same glass and round corners on folders, dialogs, notices and the window switcher
b appfolder pipeline-auto-mode true; b appfolder pipeline-dark pipeline_cristal; b appfolder pipeline-light pipeline_cristal_claro
b popup override-corner-radii true; b popup menu-corner-radius 22; b popup submenu-corner-radius 22; b popup dialog-corner-radius 30; b popup notification-corner-radius 24
b popup calendar-corner-radius 30; b popup quick-settings-corner-radius 36; b popup osd-corner-radius 28; b popup osd-window-corner-radius 48; b popup corner-radius 28
b applications pipeline-auto-mode false; b applications pipeline pipeline_cristal_ventana; b applications static-blur false
b applications opacity 255; b applications dynamic-opacity false; b applications corner-radius 24
b applications whitelist "['org.gnome.Terminal', 'gnome-terminal-server', 'org.gnome.Nautilus', 'org.gnome.Settings', 'shotwell', 'Shotwell', 'org.gnome.Shotwell']"; b applications blur true
# Terminal
P=org.gnome.Terminal.Legacy.Profile:/org/gnome/terminal/legacy/profiles:/:3ac05e00-26a0-4000-8000-0000000000ac/
s $P font 'JetBrainsMono Nerd Font 12'; s $P background-color '#0B0D14'; s $P background-transparency-percent 48; s $P foreground-color '#F5F5F7'
s $P cursor-background-color "$(python3 -I -c "import json,os;print(json.load(open(os.path.expanduser('~/.local/share/liquid4gnome/brand.json')))['color'])" 2>/dev/null || echo '#E95420')"; s $P cell-height-scale 1.15; s $P default-size-columns 104; s $P default-size-rows 27
G=${XDG_CONFIG_HOME:-$HOME/.config}/gtk-3.0/gtk.css; mkdir -p "$(dirname "$G")"; touch "$G"; sed -i '/liquid4gnome: padding/,$d; /liquid4gnome-glass/,$d' "$G"; cat >> "$G" <<'C'
/* liquid4gnome-glass: the terminal and its header bar are one sheet of glass */
terminal-window vte-terminal, vte-terminal { padding: 14px 22px 18px 22px; }
.terminal-window headerbar.titlebar, .terminal-window headerbar.titlebar.default-decoration, .terminal-window headerbar.titlebar.default-decoration:backdrop, .terminal-window headerbar.titlebar:backdrop, terminal-window.background.csd headerbar.titlebar:backdrop, terminal-window.background.csd:backdrop headerbar.titlebar {
  background-image: none; background-color: rgba(11, 13, 20, 0.52); border: none; box-shadow: inset 0 1px rgba(255, 255, 255, 0.22); }
.terminal-window headerbar.titlebar button:not(.titlebutton) { background-color: transparent; background-image: none; border: none; box-shadow: none; }
.terminal-window headerbar.titlebar button:not(.titlebutton):hover { background-color: rgba(255, 255, 255, 0.14); }
.terminal-window notebook, .terminal-window notebook > stack, .terminal-window > box, terminal-window > box, terminal-window notebook { border: none; box-shadow: none; }
.terminal-window headerbar.titlebar .title { font-weight: 500; opacity: 0.75; }
/* only the terminal has blur behind it: any other see-through window mixes its text with what is underneath */
.background.csd:not(.terminal-window):not(.popup), .background.csd:not(.terminal-window):not(.popup):backdrop { background-color: #242424; }
/* maximised windows reach the edges of the screen: square corners, or the wallpaper shows through them */
.maximized decoration, .maximized decoration:backdrop, .background.csd.maximized, .maximized .titlebar, .maximized .titlebar:backdrop,
.maximized headerbar, .maximized headerbar:backdrop, .maximized headerbar:first-child, .maximized headerbar:last-child,
.maximized headerbar.titlebar, .maximized headerbar.titlebar:backdrop, .maximized .titlebar headerbar { border-radius: 0; }
/* menus of older programs, same look as the new ones */
menu, .menu, .context-menu { background-color: #1e2027; border: 1px solid rgba(255, 255, 255, 0.2); border-radius: 14px; padding: 6px; }
.csd.popup, .csd.popup decoration { border-radius: 14px; }
menu menuitem, .menu menuitem { border-radius: 9px; }
/* selection on the desktop in blue: desktop-icons-ng takes the colour from a loose .view, the only one without a position */
.view:not(:nth-child(n)) { color: #0a84ff; }
/* maximised: the notch extension puts the window buttons on the top bar, so a title bar with nothing else goes away */
/* GTK reserves the height of the title even when it is hidden: the negative margin takes it back */
.maximized headerbar.default-decoration, .maximized headerbar.default-decoration:backdrop { min-height: 19px; margin-top: -18px; padding: 0; border: none; box-shadow: none; background: #242424; }
.maximized headerbar.default-decoration * { min-height: 0; padding: 0; margin-top: 0; margin-bottom: 0; font-size: 1px; opacity: 0; }
.maximized headerbar button.titlebutton { min-width: 0; min-height: 0; padding: 0; margin: -8px -10px; opacity: 0; }
C
for v in Dark Light; do C=~/.themes/MacTahoe-$v/gnome-shell/gnome-shell.css; [ -f "$C" ] && sed -i '/liquid4gnome-glass/,$d' "$C"; done
# Lock screen: almost sharp photo, big clock, glass password box
b lockscreen pipeline-auto-mode false; b lockscreen pipeline pipeline_cristal_bloqueo
# Sidebar: selected folder in white on blue
for G in ${XDG_CONFIG_HOME:-$HOME/.config}/gtk-4.0/gtk-{Dark,Light}.css; do [ -f "$G" ] || continue; sed -i '/liquid4gnome-glass/,$d' "$G"; cat >> "$G" <<'C'
/* liquid4gnome-glass: selected folder */
/* maximised: the window buttons are on the top bar */
window.maximized headerbar windowcontrols button { min-width: 0; min-height: 0; padding: 0; margin: 0; opacity: 0; }
window.maximized headerbar windowcontrols button > image { -gtk-icon-size: 0; }
window.maximized headerbar windowcontrols { border-spacing: 0; margin: 0; padding: 0; }
/* menus of the programs: same round corners and bright rim. The desktop cannot bend what is behind them, so almost solid */
popover > contents, popover.menu > contents, popover.menu.background > contents, menubar > item popover.menu.background > contents { border-radius: 18px; background-color: MENU_BG; border: 1px solid MENU_RIM; box-shadow: inset 0 1px 1px MENU_LUZ, 0 8px 24px rgba(0, 0, 0, 0.28); }
popover.menu modelbutton { border-radius: 11px; min-height: 26px; transition: background-color 110ms; }
/* hide the truncated title next to the search button */
.sidebar-pane headerbar windowtitle, .sidebar-pane headerbar windowtitle label, .sidebar-pane headerbar .title { opacity: 0; font-size: 1px; }
.nautilus-window .sidebar-pane placessidebar .navigation-sidebar:not(.view) > row:selected, .sidebar-pane list.navigation-sidebar:not(.view) > row:selected { background-color: alpha(@accent_bg_color, 0.85); color: #ffffff; }
.nautilus-window .sidebar-pane placessidebar .navigation-sidebar:not(.view) > row:selected label, .nautilus-window .sidebar-pane placessidebar .navigation-sidebar:not(.view) > row:selected image { color: #ffffff; }
C
case "$G" in *Dark*) M='rgba(30, 32, 39, 0.96)|rgba(255, 255, 255, 0.2)|rgba(255, 255, 255, 0.24)' ;; *) M='rgba(248, 249, 251, 0.96)|rgba(0, 0, 0, 0.1)|rgba(255, 255, 255, 0.95)' ;; esac
IFS='|' read -r m1 m2 m3 <<< "$M"; sed -i "s/MENU_BG/$m1/; s/MENU_RIM/$m2/; s/MENU_LUZ/$m3/" "$G"
done
# Without the notch extension (Cinnamon) nothing puts the buttons on the top bar: maximised windows keep their own
[ -d "$X/notch-mac@local" ] || sed -i -E '/^\.maximized headerbar(\.default-decoration|\ button\.titlebutton)/d; /^window\.maximized headerbar windowcontrols/d' "${XDG_CONFIG_HOME:-$HOME/.config}"/gtk-3.0/gtk.css "${XDG_CONFIG_HOME:-$HOME/.config}"/gtk-4.0/gtk-{Dark,Light}.css 2>/dev/null
true
python3 -I ~/.local/share/liquid4gnome/dock-look.py
