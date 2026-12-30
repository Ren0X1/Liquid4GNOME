#!/bin/bash
# Admin part. Usage: sudo bash system.sh STEP...   Steps: dns update cleanup packages prism proton login boot | undo-dns undo-login undo-boot
[ "$(id -u)" = 0 ] || { echo "Run it with sudo"; exit 1; }
[ $# -gt 0 ] || { sed -n 2p "$0"; exit 1; }
Q=$(dirname "$(readlink -f "$0")"); K=/root/liquid4gnome-backup; mkdir -p "$K"; . /etc/os-release
U=${SUDO_USER:-$(id -nu "${PKEXEC_UID:-0}")}; H=$(getent passwd "$U" | cut -d: -f6); L=$H/.local/share/liquid4gnome
APT="apt-get -y -o DPkg::Lock::Timeout=600 -o Dpkg::Options::=--force-confdef -o Dpkg::Options::=--force-confold"; export DEBIAN_FRONTEND=noninteractive LC_ALL=C.UTF-8
stop() { echo "STOPPED: $1"; exit 1; }
needs_install() { [ -f "$L/brand.json" ] || stop "run install.sh first (as $U, without sudo)"; }
gdm() { /usr/share/gdm/generate-config; }
G=/usr/share/gdm/dconf/95-liquid4gnome; T=/usr/share/plymouth/themes/liquid4gnome; V=$(uname -r); I=/boot/initrd.img-$V; SG=/etc/lightdm/slick-greeter.conf
B=/usr/share/backgrounds/liquid4gnome; W=/usr/local/lib/liquid4gnome/login-wallpaper; LU=/etc/systemd/system/liquid4gnome-login

dns() { command -v nmcli >/dev/null || stop "NetworkManager not found"
  [ -s "$K/dns.txt" ] || nmcli -t -f UUID,TYPE con show | grep -E ':(802-11-wireless|802-3-ethernet)$' | cut -d: -f1 | while read -r u; do echo "$u|$(nmcli -g ipv4.dns con show "$u")|$(nmcli -g ipv4.ignore-auto-dns con show "$u")"; done > "$K/dns.txt"
  nmcli -t -f UUID,TYPE con show | grep -E ':(802-11-wireless|802-3-ethernet)$' | cut -d: -f1 | while read -r u; do [ "$(nmcli -g ipv4.method con show "$u")" = shared ] && continue; nmcli con mod "$u" ipv4.dns "1.1.1.1 8.8.8.8" ipv4.ignore-auto-dns yes || echo "FAILED: $u"; done
  nmcli -t -f DEVICE,TYPE,STATE dev | grep -E ':(wifi|ethernet):connected' | cut -d: -f1 | while read -r d; do nmcli dev reapply "$d" >/dev/null || echo "$d: applies on the next connection"; done
  sleep 2; getent hosts example.com >/dev/null && echo "DNS OK: $(nmcli -g IP4.DNS dev show 2>/dev/null | xargs)" || { undo_dns; stop "no name resolution, previous DNS restored"; }; }
undo_dns() { [ -s "$K/dns.txt" ] || return; while IFS='|' read -r u d a; do nmcli con mod "$u" ipv4.dns "${d//|/ }" ipv4.ignore-auto-dns "${a:-no}"; done < "$K/dns.txt"
  nmcli -t -f DEVICE,TYPE,STATE dev | grep -E ':(wifi|ethernet):connected' | cut -d: -f1 | xargs -r -n1 nmcli dev reapply >/dev/null; echo "DNS restored"; }

update() { dpkg --audit | grep -q . && stop "dpkg has half-installed packages: fix that first"
  $APT update || stop "apt update failed: look at the repository in the message above"
  S=$(apt-get -s dist-upgrade) || stop "apt cannot work out the upgrade"; R=$(grep '^Remv' <<< "$S" | awk '{print $2}')
  [ -n "$R" ] && echo "Would remove: $(xargs <<< "$R")"
  grep -qxE '(gnome-shell|gdm3|lightdm|cinnamon|nemo|mutter|network-manager|xserver-xorg|mint-meta-.*|nvidia-driver-.*|linux-generic.*)' <<< "$R" && stop "the upgrade wants to remove core packages; look into it before going on"
  $APT dist-upgrade || stop "the upgrade failed"; command -v flatpak >/dev/null && flatpak update -y --noninteractive; command -v snap >/dev/null && snap refresh
  echo "UP TO DATE: $PRETTY_NAME, $(apt-get -s dist-upgrade | grep -c '^Inst') packages left"; [ -e /var/run/reboot-required ] && echo "REBOOT NEEDED before going on"
  command -v fwupdmgr >/dev/null && echo "Firmware is NOT touched. Ask first: fwupdmgr get-updates"; return 0; }
cleanup() { echo "To be removed:"; apt-get -s autoremove --purge | awk '/^Purg|^Remv/{print "  "$2}'; apt-get -s autoremove --purge | grep -qE '^(Purg|Remv) (gnome-shell|gdm3|lightdm|cinnamon|mint-meta-|nvidia-driver-|network-manager )' && stop "it includes core packages"; $APT autoremove --purge; apt-get clean; }

packages() { $APT update -qq || stop "apt update failed"; mapfile -t P < <(sed 's/#.*//; s/[[:space:]]//g' "$Q/packages.txt" | grep .); Y=(); N=()
  lspci 2>/dev/null | grep -iE 'vga|3d' | grep -qi intel && P+=(intel-media-va-driver-non-free vainfo)
  for p in "${P[@]}"; do case "$p" in gnome-*|resources) command -v gnome-shell >/dev/null || [ "$p" = gnome-terminal ] || continue;; esac
    c=$(apt-cache policy "$p" | awk '/Candidate:/{print $2}'); [ -n "$c" ] && [ "$c" != "(none)" ] && Y+=("$p") || N+=("$p"); done
  S=$(apt-get -s install "${Y[@]}") || stop "apt cannot install the list"; R=$(grep '^Remv' <<< "$S" | awk '{print $2}'); [ -z "$R" ] || stop "installing would remove: $(xargs <<< "$R")"
  $APT install "${Y[@]}" || stop "installation failed"; echo "INSTALLED: ${#Y[@]} packages"; [ ${#N[@]} -eq 0 ] || echo "NOT IN THE REPOS HERE: ${N[*]}"; }
prism() { F=$(mktemp -d); chmod 755 "$F"; curl -fsSL -o "$F/prism.deb" https://github.com/FortoGraphy/prism-download-manager/releases/download/v1.4.5/Prism_1.4.5_amd64.deb || stop "download failed"
  echo "8855ed7c219f238074a3a78836259b856661ef3b314b862dfa3b0bada459ddde  $F/prism.deb" | sha256sum -c --quiet || stop "the file is not the one that was checked"; chmod 644 "$F/prism.deb"; $APT install "$F/prism.deb"; rm -rf "$F"; }

# Windows programs with Proton, without Steam: umu-launcher, which downloads GE-Proton the first time it runs
proton() { case "${UBUNTU_CODENAME:-$VERSION_CODENAME}" in
  resolute) S=5ec92ee8b2f3066d927d573cb485759dd96c3bdf73d25b0a39ec110fb974b502;; noble) S=86b7a234f77fbcd13699654656192a12ed3852ec2bcc721506ae4f91436b3793;;
  *) stop "no umu-launcher checked for this release: see https://github.com/Open-Wine-Components/umu-launcher/releases";; esac
  C=${UBUNTU_CODENAME:-$VERSION_CODENAME}; F=$(mktemp -d); chmod 755 "$F"; R=https://github.com/Open-Wine-Components/umu-launcher/releases/download/1.4.4
  curl -fsSL -o "$F/python3-umu.deb" "$R/python3-umu-launcher_1.4.4-1_amd64_ubuntu-$C.deb" && curl -fsSL -o "$F/umu.deb" "$R/umu-launcher_1.4.4-1_all_ubuntu-$C.deb" || stop "download failed"
  printf '%s\n' "$S  $F/python3-umu.deb" "8d11aa5bf0edaa988a4cbb04a1414a3d2249128913e6130e6a2a8528c9ef31b1  $F/umu.deb" | sha256sum -c --quiet || stop "the files are not the ones that were checked"
  chmod 644 "$F"/*.deb; $APT install "$F/python3-umu.deb" "$F/umu.deb" || stop "umu-launcher was not installed"; rm -rf "$F"
  # On Ubuntu 26.04 its AppArmor link points to a file that moved, and one broken link makes apparmor.service fail
  A=/etc/apparmor.d/bwrap-userns-restrict; [ -L $A-umu ] && [ ! -e $A-umu ] && [ -f $A ] && rm $A-umu && systemctl restart apparmor
  systemctl is-failed -q apparmor && echo "FAILED: apparmor.service, see journalctl -u apparmor"
  [ -f "$L/proton.sh" ] && runuser -u "$U" -- env HOME="$H" bash "$L/proton.sh" || echo "install.sh will make .exe files open with Proton"; }

# A different landscape on the login screen on every boot, and every 5 minutes for when you log out
login_wallpapers() { mkdir -p $B/login "$(dirname $W)"; install -m644 "$Q"/liquid/boot/login/*.jpg $B/login/ || { echo "FAILED: login photos, one fixed photo is used"; return; }; chmod 755 $B $B/login
  cat > $W <<'S'
#!/bin/bash
# Picks a random login screen photo, never the one already there
D=/usr/share/backgrounds/liquid4gnome; N=$(find $D/login -name '*.jpg' ! -name "$(basename "$(readlink $D/login.jpg)")" -printf '%f\n' | shuf -n1)
[ -n "$N" ] && ln -sfn "login/$N" $D/.new && mv -T $D/.new $D/login.jpg
S
  chmod 755 $W; printf '%s\n' '[Unit]' 'Description=Random landscape on the login screen' 'Before=display-manager.service' '[Service]' 'Type=oneshot' "ExecStart=$W" '[Install]' 'WantedBy=graphical.target' > $LU.service
  printf '%s\n' '[Unit]' 'Description=Change the landscape of the login screen' '[Timer]' 'OnActiveSec=5min' 'OnUnitInactiveSec=5min' 'AccuracySec=30s' '[Install]' 'WantedBy=timers.target' > $LU.timer
  systemctl daemon-reload; systemctl enable -q liquid4gnome-login.service && systemctl enable -q --now liquid4gnome-login.timer && systemctl start liquid4gnome-login.service && echo "LOGIN WALLPAPERS OK: $(readlink $B/login.jpg)" || echo "FAILED: login wallpapers do not rotate"; }
login() { needs_install; for i in Cristal MacTahoe MacTahoe-dark MacTahoe-dark-cursors; do rm -rf "/usr/share/icons/$i"; cp -r "$H/.local/share/icons/$i" /usr/share/icons/; chown -R root:root "/usr/share/icons/$i"; chmod -R u=rwX,go=rX "/usr/share/icons/$i"; done
  install -Dm644 "$L/boot/login.jpg" $B/login.jpg; login_wallpapers; install -Dm644 "$L/boot/logo.svg" /usr/share/backgrounds/liquid4gnome/logo.svg; chmod 755 /usr/share/backgrounds/liquid4gnome
  D=$(basename "$(cat /etc/X11/default-display-manager 2>/dev/null || readlink -f /etc/systemd/system/display-manager.service)" .service)
  case "$D" in
  gdm*) [ -x /usr/share/gdm/generate-config ] && [ -d /usr/share/gdm/dconf ] || stop "this GDM is laid out differently: do it by hand"
    cat > $G <<'D'
[org/gnome/desktop/interface]
color-scheme='prefer-dark'
cursor-theme='MacTahoe-dark-cursors'
icon-theme='Cristal'
font-name='Inter 11'
clock-show-weekday=true

[org/gnome/desktop/a11y/applications]
screen-reader-enabled=false

[org/gnome/login-screen]
logo='/usr/share/backgrounds/liquid4gnome/logo.svg'

[com/ubuntu/login-screen]
background-picture-uri='file:///usr/share/backgrounds/liquid4gnome/login.jpg'
background-size='cover'
background-repeat='no-repeat'
D
    chmod 644 $G; gdm && echo "LOGIN OK (GDM)" || { rm -f $G; gdm; stop "GDM rejected the settings, login screen left as it was"; };;
  lightdm) [ -e /usr/sbin/slick-greeter ] || [ -e /usr/bin/slick-greeter ] || stop "LightDM without slick-greeter: do it by hand"
    rm -rf /usr/share/themes/MacTahoe-Dark; cp -r "$H/.themes/MacTahoe-Dark" /usr/share/themes/; chown -R root:root /usr/share/themes/MacTahoe-Dark; chmod -R u=rwX,go=rX /usr/share/themes/MacTahoe-Dark
    if [ ! -e "$K/slick.done" ]; then [ -e $SG ] && cp -p $SG "$K/slick-greeter.conf"; touch "$K/slick.done"; fi
    python3 -I - $SG <<'P'
import configparser,sys,os
c=configparser.ConfigParser(interpolation=None); c.optionxform=str
if os.path.exists(sys.argv[1]): c.read(sys.argv[1])
if 'Greeter' not in c: c['Greeter']={}
c['Greeter'].update({'background':'/usr/share/backgrounds/liquid4gnome/login.jpg','draw-user-backgrounds':'false','theme-name':'MacTahoe-Dark','icon-theme-name':'Cristal','cursor-theme-name':'MacTahoe-dark-cursors','font-name':'Inter 11','draw-grid':'false'})
c.write(open(sys.argv[1],'w'),space_around_delimiters=False)
P
    echo "LOGIN OK (LightDM)";;
  *) stop "display manager '$D' not supported: do it by hand";; esac; }
undo_login() { [ -e $LU.timer ] && { systemctl disable -q --now liquid4gnome-login.timer; systemctl disable -q liquid4gnome-login.service; rm -f $LU.service $LU.timer $W; systemctl daemon-reload; }; [ -e $G ] && { rm -f $G; gdm; }; if [ -e "$K/slick.done" ]; then [ -e "$K/slick-greeter.conf" ] && cp -p "$K/slick-greeter.conf" $SG || rm -f $SG; rm -f "$K/slick.done"; fi; echo "Login screen restored"; }

boot() { needs_install; command -v update-initramfs >/dev/null && command -v lsinitramfs >/dev/null || stop "this system does not use initramfs-tools: do it by hand"
  [ -f "$I" ] || stop "$I not found"; ls /usr/lib/*/plymouth/two-step.so >/dev/null 2>&1 || stop "the plymouth two-step module is missing (package plymouth-theme-spinner or plymouth-themes)"
  M=$(( $(stat -c %s "$I") / 1048576 )); [ "$(df --output=avail -m /boot | tail -1)" -gt $((M*3/2)) ] || stop "/boot has too little free space"; [ "$(df --output=avail -m /root | tail -1)" -gt $((M*2)) ] || stop "too little space for the backup"
  [ -f "$K/initrd-$V.bak" ] || cp -p "$I" "$K/initrd-$V.bak" || stop "no backup, nothing touched"
  [ -f "$K/plymouth.txt" ] || update-alternatives --query default.plymouth 2>/dev/null | awk '/^Value/{print $2}' > "$K/plymouth.txt"
  lsinitramfs "$I" | grep -oE '[^/]+\.ko(\.zst|\.xz)?$' | sort -u > "$K/before.txt"
  rm -rf $T; cp -r "$L/boot/liquid4gnome" $T; chown -R root:root $T; chmod -R u=rwX,go=rX $T
  bad() { undo_theme; cp -p "$K/initrd-$V.bak" "$I"; sync; stop "$1. Boot left as it was"; }
  update-alternatives --install /usr/share/plymouth/themes/default.plymouth default.plymouth $T/liquid4gnome.plymouth 200 || bad "alternative"; update-alternatives --set default.plymouth $T/liquid4gnome.plymouth
  update-initramfs -u -k "$V" || bad "could not rebuild the image"; lsinitramfs "$I" > "$K/list.txt" || bad "unreadable image"
  grep -oE '[^/]+\.ko(\.zst|\.xz)?$' "$K/list.txt" | sort -u > "$K/after.txt"; F=$(comm -23 "$K/before.txt" "$K/after.txt" | wc -l); [ "$F" = 0 ] || bad "$F modules missing"
  for f in liquid4gnome.plymouth throbber-0001.png watermark.png; do grep -q "themes/liquid4gnome/$f" "$K/list.txt" || bad "missing $f"; done; grep -q 'plymouth/two-step.so' "$K/list.txt" || bad "missing two-step.so"
  sync; echo "BOOT OK: $(wc -l < "$K/after.txt") modules, none missing"; }
undo_theme() { update-alternatives --remove default.plymouth $T/liquid4gnome.plymouth; P=$(cat "$K/plymouth.txt" 2>/dev/null); [ -n "$P" ] && [ -e "$P" ] && [ "$P" != "$T/liquid4gnome.plymouth" ] && update-alternatives --set default.plymouth "$P"; }
undo_boot() { undo_theme; rm -rf $T; update-initramfs -u -k "$V" && echo "Boot splash restored"; }

for s in "$@"; do case "$s" in dns|update|cleanup|packages|prism|proton|login|boot|undo-dns|undo-login|undo-boot) echo "== $s"; ${s//-/_};; *) stop "unknown step: $s";; esac; done
