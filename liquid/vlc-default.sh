#!/bin/bash
# VLC for every video and audio type
V=$(ls /usr/share/applications/vlc.desktop /var/lib/flatpak/exports/share/applications/org.videolan.VLC.desktop 2>/dev/null | head -1); [ -n "$V" ] || { echo "VLC is not installed"; exit 1; }
ID=$(basename "$V"); T=$( (cat /usr/share/applications/*.desktop 2>/dev/null | grep '^MimeType=' | cut -d= -f2 | tr ';' '\n' | grep -E '^(audio|video)/|^application/(ogg|x-ogg|vnd\.rn-realmedia|x-matroska|mxf|x-flac|x-flash-video|vnd\.apple\.mpegurl|xspf\+xml|x-quicktime-media-link|x-quicktimeplayer)$'
 printf '%s\n' video/mp4 video/x-matroska video/webm video/quicktime video/x-msvideo video/mpeg video/x-ms-wmv video/x-flv video/3gpp video/mp2t audio/mpeg audio/flac audio/ogg audio/x-wav audio/mp4 audio/aac audio/x-opus+ogg audio/webm audio/x-ms-wma) | sort -u)
xargs xdg-mime default "$ID" <<< "$T"; F=0; for m in video/mp4 video/x-matroska video/webm video/x-msvideo audio/mpeg audio/flac audio/ogg audio/x-wav audio/mp4; do [ "$(xdg-mime query default $m)" = "$ID" ] || { echo "no: $m"; F=1; }; done
[ $F = 0 ] && echo "VLC is the default for $(wc -l <<< "$T") audio and video types"
