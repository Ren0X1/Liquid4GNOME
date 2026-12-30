#!/bin/bash
# Windows programs with Proton (umu-launcher + GE-Proton), without Steam. No arguments: open .exe and .msi files with it. With a file: run it
export PROTONPATH=${PROTONPATH:-GE-Proton} GAMEID=${GAMEID:-umu-default}
command -v umu-run >/dev/null || { echo "umu-launcher is not installed: sudo bash system.sh proton"; exit 1; }
if [ $# -gt 0 ]; then
  case "${1,,}" in *.msi) exec umu-run msiexec /i "$@";; esac
  [ -f "$1" ] && cd "$(dirname "$(readlink -f "$1")")"; exec umu-run "$@"
fi
A="$HOME/.local/share/applications"; mkdir -p "$A"; T="application/x-ms-dos-executable application/x-msdownload application/vnd.microsoft.portable-executable application/x-msi"
printf '%s\n' '[Desktop Entry]' 'Type=Application' 'Name=Proton' 'Comment=Run Windows programs' 'Comment[es]=Ejecuta programas de Windows' "Exec=\"$(readlink -f "$0")\" %f" 'Icon=application-x-ms-dos-executable' 'NoDisplay=true' "MimeType=${T// /;};" > "$A/liquid4gnome-proton.desktop"
update-desktop-database -q "$A" 2>/dev/null; xdg-mime default liquid4gnome-proton.desktop $T
[ "$(xdg-mime query default application/vnd.microsoft.portable-executable)" = liquid4gnome-proton.desktop ] && echo "PROTON OK: .exe and .msi files open with it" || { echo "FAILED: .exe files do not open with Proton"; exit 1; }
