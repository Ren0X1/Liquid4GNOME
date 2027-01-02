#!/bin/bash
# Admin part. Usage: sudo bash system.sh STEP...   Steps: dns update cleanup packages prism proton login boot boot-check | undo-dns undo-login undo-boot
[ "$(id -u)" = 0 ] || { echo "Run it with sudo"; exit 1; }
[ $# -gt 0 ] || { sed -n 2p "$0"; exit 1; }
Q=$(dirname "$(readlink -f "$0")"); K=/root/liquid4gnome-backup; mkdir -p "$K"; . /etc/os-release
U=${SUDO_USER:-$(id -nu "${PKEXEC_UID:-0}")}; H=$(getent passwd "$U" | cut -d: -f6); L=$H/.local/share/liquid4gnome
APT="apt-get -y -o DPkg::Lock::Timeout=600 -o Dpkg::Options::=--force-confdef -o Dpkg::Options::=--force-confold"; export DEBIAN_FRONTEND=noninteractive LC_ALL=C.UTF-8
stop() { echo "STOPPED: $1"; exit 1; }
needs_install() { [ -f "$L/brand.json" ] || stop "run install.sh first (as $U, without sudo)"; }
gdm() { /usr/share/gdm/generate-config; }
G=/usr/share/gdm/dconf/95-liquid4gnome; T=/usr/share/plymouth/themes/liquid4gnome; V=$(uname -r); SG=/etc/lightdm/slick-greeter.conf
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

# Boot splash. Works with initramfs-tools (Mint, Debian, older Ubuntu) and dracut (Ubuntu from 25.10, Fedora, openSUSE)
PC=/etc/plymouth/plymouthd.conf; GC=/etc/default/grub.d/95-liquid4gnome.cfg; NC=/etc/modprobe.d/liquid4gnome-nvidia.conf
boot_tool() { if command -v lsinitramfs >/dev/null && dpkg -S "$(readlink -f "$(command -v update-initramfs)")" 2>/dev/null | grep -q '^initramfs-tools'; then echo initramfs; elif command -v dracut >/dev/null && command -v lsinitrd >/dev/null; then echo dracut; fi; }
image() { local f; for f in "/boot/initrd.img-$1" "/boot/initramfs-$1.img" "/boot/initrd-$1"; do [ -f "$f" ] && { echo "$f"; return; }; done; return 1; }
image_list() { if [ "$BT" = dracut ]; then lsinitrd "$1" | awk '/^[-ldcbps][rwxsStT-]{9}/{print $9}'; else lsinitramfs "$1"; fi; }
image_build() { if [ "$BT" = dracut ]; then dracut --force "$(image "$1")" "$1"; else update-initramfs -u -k "$1"; fi; }
drivers() { grep -oE '[^/]+\.ko(\.zst|\.xz|\.gz)?$' "$1" | sort -u; }
# Of these files, the modules this computer is using. A newer initramfs tool may drop others on its own, with or without our theme
in_use() { local m n; for m in "$@"; do n=${m%%.ko*}; grep -q "^${n//-/_} " /proc/modules && printf '%s ' "$m"; done; }
# The kernel in use and the newest one: after an update they differ, and the next boot uses the newest
kernels() { { echo "$V"; ls /lib/modules | sort -V | while read -r k; do image "$k" >/dev/null && echo "$k"; done | tail -1; } | awk '!s[$0]++'; }
set_theme() { if command -v update-alternatives >/dev/null && update-alternatives --query default.plymouth >/dev/null 2>&1; then
    update-alternatives --install /usr/share/plymouth/themes/default.plymouth default.plymouth $T/liquid4gnome.plymouth 200 && update-alternatives --set default.plymouth $T/liquid4gnome.plymouth
  elif command -v plymouth-set-default-theme >/dev/null; then plymouth-set-default-theme liquid4gnome
  else update-alternatives --install /usr/share/plymouth/themes/default.plymouth default.plymouth $T/liquid4gnome.plymouth 200; fi; }
theme_now() { update-alternatives --query default.plymouth 2>/dev/null | awk '/^Value/{print $2}' | grep . || { command -v plymouth-set-default-theme >/dev/null && plymouth-set-default-theme; }; }
# plymouthd.conf wins over the default theme, so an old Theme= line there hides ours. UseSimpledrm draws before the real graphics driver loads.
# Plymouth refuses that early screen at 640x480, 800x600 and 1024x768 (usual on BIOS) until DeviceTimeout, 8 s by default: too late
set_conf() { mkdir -p /etc/plymouth; [ -e "$K/plymouthd.conf" ] || [ -e "$K/plymouthd.none" ] || { [ -f $PC ] && cp -p $PC "$K/plymouthd.conf" || touch "$K/plymouthd.none"; }
  { [ -f $PC ] && grep -vE '^[[:space:]]*(\[Daemon\]|Theme|ThemeDir|UseSimpledrm|UseSimpledrmNoLuks|DeviceTimeout)[[:space:]]*(=|$)' $PC; } > $PC.new; printf "[Daemon]\nTheme=liquid4gnome\nUseSimpledrm=1\n$(early_screen && echo 'DeviceTimeout=0.5\n')" | cat - $PC.new > $PC.tmp; rm -f $PC.new; chmod 644 $PC.tmp; mv $PC.tmp $PC; }
early_screen() { journalctl -k -b --no-pager 2>/dev/null | grep -qiE 'simpledrm|simple-framebuffer'; }
undo_conf() { if [ -f "$K/plymouthd.conf" ]; then cp -p "$K/plymouthd.conf" $PC; elif [ -f "$K/plymouthd.none" ]; then rm -f $PC; fi; rm -f $NC; }
# NVIDIA only takes over the boot screen cleanly with both options on. Written only if the driver in use has one of them off
set_nvidia() { local d=/sys/module/nvidia_drm/parameters; [ -d $d ] || return 0; [ "$(cat $d/modeset)" = Y ] && { [ ! -f $d/fbdev ] || [ "$(cat $d/fbdev)" = Y ]; } && return 0
  echo "options nvidia-drm modeset=1$([ -f $d/fbdev ] && echo ' fbdev=1')" > $NC; echo "NVIDIA: boot screen options turned on"; }
# Without "splash" in the kernel line Plymouth stays hidden. Adds only the words that are missing, and keeps every entry of the boot menu
entries() { grep -cE '^[[:space:]]*(menuentry|submenu) ' /boot/grub/grub.cfg; }
set_splash() { grep -qw splash /proc/cmdline && return 0
  local new; new=$( { . /etc/default/grub; for f in /etc/default/grub.d/*.cfg; do [ -f "$f" ] && . "$f"; done; } >/dev/null 2>&1; l=" $GRUB_CMDLINE_LINUX $GRUB_CMDLINE_LINUX_DEFAULT "; for w in quiet splash; do [[ "$l" == *" $w "* ]] || printf ' %s' $w; done )
  [ -f /boot/grub/grub.cfg ] && command -v update-grub >/dev/null && grep -q 'default/grub.d' "$(command -v grub-mkconfig)" || { echo "TO DO BY HAND: add 'quiet splash' to the kernel line"; return 0; }
  [ -n "$new" ] && { mkdir -p /etc/default/grub.d; echo "GRUB_CMDLINE_LINUX_DEFAULT=\"\$GRUB_CMDLINE_LINUX_DEFAULT$new\"" > $GC; }
  local n; n=$(entries); cp -p /boot/grub/grub.cfg "$K/grub.cfg"
  if update-grub >"$K/update-grub.log" 2>&1 && [ "$(entries)" -ge "$n" ] && grep -qE '^[[:space:]]*linux.* splash' /boot/grub/grub.cfg; then echo "Kernel line: splash added, $(entries) boot menu entries"; else rm -f $GC; cp -p "$K/grub.cfg" /boot/grub/grub.cfg; echo "TO DO BY HAND: could not add 'splash' to the kernel line, boot menu left as it was"; fi; }
boot() { needs_install; local k i f m gone; BT=$(boot_tool); [ -n "$BT" ] || stop "this system uses neither initramfs-tools nor dracut: do it by hand"
  image "$V" >/dev/null || stop "no boot image for $V"; [ -n "$(ls /usr/lib/*/plymouth/two-step.so /usr/lib*/plymouth/two-step.so 2>/dev/null)" ] || stop "the plymouth two-step module is missing (package plymouth-theme-spinner, plymouth-themes or plymouth-plugin-two-step)"
  for k in $(kernels); do i=$(image "$k"); m=$(( $(stat -c %s "$i") / 1048576 )); [ "$(df --output=avail -m /boot | tail -1)" -gt $((m*3/2)) ] || stop "/boot has too little free space"; [ "$(df --output=avail -m /root | tail -1)" -gt $((m*3)) ] || stop "too little space for the backup"
    cp -p "$i" "$K/initrd-$k.bak" && image_list "$i" > "$K/list-$k.old" && drivers "$K/list-$k.old" > "$K/before-$k.txt" && [ -s "$K/list-$k.old" ] || stop "no backup, nothing touched"; done
  [ -f "$K/plymouth.txt" ] || theme_now > "$K/plymouth.txt"
  for f in lock entry bullet; do [ -s "$L/boot/liquid4gnome/$f.png" ] || stop "the theme has no $f.png: run update.sh first (as $U, without sudo)"; done
  rm -rf $T; cp -r "$L/boot/liquid4gnome" $T; chown -R root:root $T; chmod -R u=rwX,go=rX $T
  bad() { undo_theme; undo_conf; for k in $(kernels); do cp -p "$K/initrd-$k.bak" "$(image "$k")"; done; sync; stop "$1. Boot left as it was"; }
  set_theme || bad "alternative"; set_conf; set_nvidia
  for k in $(kernels); do image_build "$k" || bad "could not rebuild the image of $k"; image_list "$(image "$k")" > "$K/list-$k.txt" || bad "unreadable image"
    drivers "$K/list-$k.txt" > "$K/after-$k.txt"; gone=$(comm -23 "$K/before-$k.txt" "$K/after-$k.txt"); i=$(in_use $gone); [ -z "$i" ] || bad "drivers in use missing in $k: $i"
    for f in themes/liquid4gnome/{liquid4gnome.plymouth,throbber-0001.png,watermark.png,lock.png,entry.png,bullet.png} plymouth/two-step.so; do grep -q "$f" "$K/list-$k.txt" || bad "missing $f in $k"; done
    echo "BOOT OK: $k, $(wc -l < "$K/after-$k.txt") modules, every driver in use is there$([ -n "$gone" ] && echo " (the newer tool left out, not used here: $(echo $gone))")"; done
  set_splash; sync; echo "Reboot to see it. If it does not show: sudo bash system.sh boot-check"; }
# Read-only: every known reason for the splash not to show
boot_check() { local k p d=/sys/module/nvidia_drm/parameters; BT=$(boot_tool); say() { printf '%-4s %s\n' "$1" "$2"; }
  echo "$PRETTY_NAME, kernel $V, ${BT:-no known image tool}, plymouth $(dpkg-query -W -f='${Version}' plymouth 2>/dev/null || rpm -q plymouth 2>/dev/null)"
  grep -qw splash /proc/cmdline && say ok "the kernel line has splash" || say BAD "the kernel line has no splash"
  for p in nosplash nomodeset plymouth.enable=0 console=tty console=ttyS; do grep -qE "(^| )$p" /proc/cmdline && say BAD "the kernel line has $p"; done
  p=$(theme_now); [[ "$p" == *liquid4gnome* ]] && say ok "default theme" || say BAD "the default theme is ${p:-none}"
  p=$(grep -hE '^[[:space:]]*Theme=' $PC 2>/dev/null | tail -1 | cut -d= -f2); [ -z "$p" ] || [ "$p" = liquid4gnome ] && say ok "plymouthd.conf" || say BAD "plymouthd.conf asks for the theme $p"
  for k in $(kernels); do image_list "$(image "$k")" > "$K/check.txt" 2>/dev/null; grep -q themes/liquid4gnome/watermark.png "$K/check.txt" && say ok "theme inside the image of $k" || say BAD "the image of $k does not have the theme"
    for p in lock entry bullet; do grep -q "themes/liquid4gnome/$p.png" "$K/check.txt" || say BAD "the image of $k has no $p.png: without it nothing is shown"; done
    grep -qE 'plymouth/renderers/drm.so' "$K/check.txt" || say BAD "the image of $k has no drm renderer"; say info "$k: graphics drivers in the image: $(drivers "$K/check.txt" | grep -E '^(nvidia.*|nouveau|amdgpu|i915|xe|radeon)\.ko' | cut -d. -f1 | tr '\n' ' ')"; done; rm -f "$K/check.txt"
  early_screen && say ok "early screen (simpledrm)" || say BAD "no early screen: the splash waits for the graphics driver"
  [ -d $d ] && say info "nvidia-drm: modeset=$(cat $d/modeset) fbdev=$(cat $d/fbdev 2>/dev/null || echo '?')"
  say info "screen drivers, in order:"; journalctl -k -b -o short-monotonic --no-pager 2>/dev/null | grep -E '\[drm\] Initialized|fb0:|frame buffer device' | cut -c1-120 | head -8
  say info "plymouth:"; journalctl -b -o short-monotonic --no-pager -u plymouth-start -u plymouth-quit 2>/dev/null | cut -c1-140 | tail -6; systemd-analyze 2>/dev/null | head -1; }
undo_theme() { P=$(cat "$K/plymouth.txt" 2>/dev/null); if update-alternatives --query default.plymouth >/dev/null 2>&1; then update-alternatives --remove default.plymouth $T/liquid4gnome.plymouth; [ -n "$P" ] && [ -e "$P" ] && [ "$P" != "$T/liquid4gnome.plymouth" ] && update-alternatives --set default.plymouth "$P"; elif command -v plymouth-set-default-theme >/dev/null; then plymouth-set-default-theme "${P:---reset}"; fi; }
undo_boot() { BT=$(boot_tool); undo_theme; undo_conf; rm -rf $T; for k in $(kernels); do image_build "$k" || echo "FAILED: image of $k"; done; if [ -f $GC ]; then rm -f $GC; update-grub >/dev/null 2>&1 || echo "FAILED: update-grub"; fi; echo "Boot splash restored"; }

for s in "$@"; do case "$s" in dns|update|cleanup|packages|prism|proton|login|boot|boot-check|undo-dns|undo-login|undo-boot) echo "== $s"; ${s//-/_};; *) stop "unknown step: $s";; esac; done
