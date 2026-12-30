#!/bin/bash
# Read-only: shows what this computer has and what can be installed
. /etc/os-release; echo "System:       $PRETTY_NAME (ID=$ID, base ${UBUNTU_CODENAME:-?})"; echo "Kernel:       $(uname -r)"
echo "Desktop:      ${XDG_CURRENT_DESKTOP:-?} / session ${XDG_SESSION_TYPE:-?}"; V=$(gnome-shell --version 2>/dev/null | grep -oE '[0-9]+' | head -1); echo "GNOME Shell:  ${V:-not installed}"; command -v cinnamon >/dev/null && echo "Cinnamon:     $(cinnamon --version 2>/dev/null)"
echo "Login:        $(basename "$(cat /etc/X11/default-display-manager 2>/dev/null || readlink /etc/systemd/system/display-manager.service)")"; echo "Sessions:     $(ls /usr/share/wayland-sessions /usr/share/xsessions 2>/dev/null | grep desktop | sort -u | tr '\n' ' ')"
echo "Boot:         $([ -d /sys/firmware/efi ] && echo UEFI || echo BIOS), $(command -v update-initramfs >/dev/null && echo initramfs-tools || echo 'NO update-initramfs'), plymouth $(command -v plymouth >/dev/null && echo yes || echo no)"
echo "Graphics:     $(lspci 2>/dev/null | grep -iE 'vga|3d' | cut -d: -f3- | tr '\n' ';')"; echo "Screens:      $(grep -l '^connected' /sys/class/drm/*/status 2>/dev/null | while read -r f; do head -1 "$(dirname "$f")/modes"; done | tr '\n' ' ')"
echo "Memory:       $(free -h | awk '/^Mem/{print $2}')   Free on /: $(df -h --output=avail / | tail -1)   /boot: $(df -h --output=avail /boot | tail -1)"
echo "DNS:          $(resolvectl dns 2>/dev/null | grep -v ': *$' | tr '\n' ' ')"; echo "Other systems: $(sudo -n os-prober 2>/dev/null || echo 'not checked (needs sudo os-prober)')"
echo "Snapshots:    timeshift $(command -v timeshift >/dev/null && echo installed || echo NO)"; echo "Upgradable:   $(apt list --upgradable 2>/dev/null | grep -c /) packages (as of the last apt update)"
echo "Extra repos:  $(grep -rlE '^(deb |URIs:)' /etc/apt/sources.list.d 2>/dev/null | xargs -r -n1 basename | tr '\n' ' ')"
if [ -n "$V" ]; then echo; echo "Extensions for GNOME $V:"; { cat "$(dirname "$0")"/extensions/*/metadata.json; F="$(dirname "$0")/liquid4gnome-bundle.tar.xz"; [ -f "$F" ] && tar -xJOf "$F" --wildcards './extensions/*/metadata.json' || echo '{"uuid":"(the rest: after downloading the bundle)","shell-version":["'"$V"'"]}'; } 2>/dev/null | python3 -I -c "
import json,sys
d=json.JSONDecoder(); t=sys.stdin.read().strip(); i=0
while i<len(t):
    m,j=d.raw_decode(t,i); i=j
    while i<len(t) and t[i].isspace(): i+=1
    ok='$V' in [str(x).split('.')[0] for x in m['shell-version']]; print('  ','YES' if ok else 'NO ',m['uuid'],'' if ok else '(has: '+' '.join(map(str,m['shell-version']))+')')"; fi
[ -n "$V" ] && [[ "$XDG_CURRENT_DESKTOP" == *GNOME* ]] && echo "=> ROUTE: GNOME" || echo "=> ROUTE: $([ -n "$V" ] && echo 'GNOME is installed but this is another session: log into GNOME' || echo 'Cinnamon or other (reduced version)')"
