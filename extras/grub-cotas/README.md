# Cotas · GRUB theme (optional)

A monochrome topographic-map theme for 1920×1080, with two big entries. Nothing in Liquid4GNOME installs it: changing GRUB can leave a computer unbootable, so it is done by hand.

- `theme/` goes to `/boot/grub/themes/cotas/`, then `GRUB_THEME`, `GRUB_GFXMODE=1920x1080,auto` and `update-grub`.
- The logos are **characters of the font**, not icons: a title starts with `U+E000` (Windows, bytes `ee 80 80`) or `U+E001` (Ubuntu, `ee 80 81`), with no space after it.
- `font/cotas.py` builds the font (needs `python3-fonttools`; run it inside `font/`). Any other distro needs its own glyph there and new `.pf2` files with `grub-mkfont`.
- `09_cotas.example` is the menu generator used on a Windows + Ubuntu laptop: `/` on ext4 with `/boot` inside it, Windows in the same EFI partition. Read it and adapt it; do not copy it as is.
- Before touching anything: copy `/etc/default/grub`, `/etc/grub.d` and `/boot/grub/grub.cfg`, keep a way to reach older kernels, and run `grub-script-check` before rebooting.
