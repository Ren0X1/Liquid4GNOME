# 💧 Liquid4GNOME

![GNOME](https://img.shields.io/badge/GNOME%20Shell-50-4A86CF?style=flat-square&logo=gnome&logoColor=white) ![Linux Mint](https://img.shields.io/badge/Linux%20Mint-27-86BE43?style=flat-square&logo=linuxmint&logoColor=white) ![Ubuntu](https://img.shields.io/badge/Ubuntu-26.04-E95420?style=flat-square&logo=ubuntu&logoColor=white) ![Wayland](https://img.shields.io/badge/Wayland-ready-FFBC00?style=flat-square&logo=wayland&logoColor=black) ![Bash](https://img.shields.io/badge/Bash-scripts-4EAA25?style=flat-square&logo=gnubash&logoColor=white) ![Python](https://img.shields.io/badge/Python-3-3776AB?style=flat-square&logo=python&logoColor=white) ![Wikimedia Commons](https://img.shields.io/badge/photos-Wikimedia%20Commons-006699?style=flat-square&logo=wikimediacommons&logoColor=white) ![License](https://img.shields.io/badge/license-GPL--3.0-blue?style=flat-square)

> **Your GNOME desktop, dressed in Liquid Glass.** Refracting menus, a dock that magnifies, a working notch, a glass terminal, and 50 landscapes of Spain that keep changing — with **your own distro's logo** everywhere, from the boot splash to the prompt. One script to install, one to undo. 💧✨

GNOME can look stunning, but getting there usually means a dozen extensions that fight each other, a theme that breaks half of the menus and an afternoon of tweaking. Liquid4GNOME is that afternoon already done: everything is configured to work together, checked step by step, and backed up before it changes. ⚡

![Desktop](docs/screenshots/desktop.jpg)

| 🎛️ Quick settings | 💻 Terminal | 📁 Files |
|---|---|---|
| ![Quick settings](docs/screenshots/quick-settings.jpg) | ![Terminal](docs/screenshots/terminal.jpg) | ![Files](docs/screenshots/files.jpg) |
| 🕳️ **The notch** | 🔒 **Lock screen** | 🌀 **Boot splash** |
| ![Notch](docs/screenshots/notch.jpg) | ![Lock screen](docs/screenshots/lock.jpg) | ![Boot splash](docs/screenshots/boot.jpg) |

---

## ✨ What you get

### 🪟 The desktop
- 💧 **Liquid Glass menus** — quick settings, calendar, notifications and app menus refract and blur what is really behind them.
- 🚢 **A liquid glass dock** that bends what is behind it, clear or smoked with the light or dark mode, swells under the pointer on springs and hides when a window needs the space.
- 🧊 **The same glass everywhere** — Wi-Fi and quick settings, calendar, notices, volume, dialogs, window switcher, folders and search, clear or smoked with the light or dark mode.
- 🧩 **Desktop widgets** — processor, graphics, memory, disk, temperatures and network, or the weather, switched with one small button. Hide them, move them or set your city in `~/.config/liquid4gnome/widget.json` (`"mostrar": false`, `"lado": "izquierda"`, `"ciudad": "Sevilla"`). The weather comes from [Open-Meteo](https://open-meteo.com/); only when you open that page, and without a city set, [GeoJS](https://www.geojs.io/) gives the approximate area of your connection.
- 🕳️ **A floating island** (laptops only) — it appears when music plays, while the battery is charging and when it runs low; hover it for the time, artwork and controls.
- 🖱️ **A desktop you can use** — icons, right click and selecting with the mouse, also outside Ubuntu.
- 🌈 **Lights that match** — optional: an RGB keyboard and mouse take the colour of each wallpaper, through OpenRGB.
- 🚦 **One bar when maximised** — the window buttons move up to the top bar and the empty title bar goes away.
- 📏 **A smart top bar** — clear over the wallpaper, darker as soon as there are windows, with the name of the current app and its menu.
- 🔴🟡🟢 **Window buttons on the left**, rounded corners and the magic lamp effect when you minimise.
- 🔒 **Lock screen** with a huge clock over an almost sharp photo, and a glass password box.
- 📌 **Folders pinned in Files** (Desktop, Downloads, Documents, Pictures, Music, Videos), like in Windows.

### 🏷️ Your distro, not somebody else's
The logo and the accent colour are picked from the system you are running and used in the top bar, the prompt, the terminal greeting, the software store icon, the login screen and the boot splash. No Apple logos.

![Distros](docs/screenshots/distros.png)

Anything not on the list gets Tux 🐧. Want to force one? `python3 ~/.local/share/liquid4gnome/branding.py fedora`

### 🇪🇸 50 landscapes of Spain
Mountains, coasts, volcanoes, forests and villages that change **every 5 minutes**, in random order, shuffled again on every login — on the desktop and on the lock screen. The login screen gets a different one, blurred, on every boot.

![Wallpapers](docs/screenshots/wallpapers.jpg)

### 💻 The terminal
One sheet of glass from the header to the prompt: JetBrains Mono Nerd Font, a clean [Powerlevel10k](https://github.com/romkatv/powerlevel10k) prompt with no coloured pills, a [fastfetch](https://github.com/fastfetch-cli/fastfetch) greeting with your logo, plus `eza`, `bat` and `fzf`.

---

## ✅ Will it work on my computer?

| System | Works? |
|--------|--------|
| 🟢 **GNOME 50** — Ubuntu 26.04, or Linux Mint 27 with GNOME installed | ✅ Yes, this is what it was made for |
| 🟡 **GNOME 46 – 49** | ⚠️ Partly — the extensions that do not match your version are skipped and listed |
| 🌿 **Cinnamon** | ⚠️ Reduced and untested — theme, icons, fonts, terminal and wallpapers; no notch, no refracting glass |
| 🎩 Fedora, 🏹 Arch, 🦎 openSUSE… | ⚠️ `install.sh` only needs GNOME; `system.sh` is for `apt`, except `boot`, which also knows `dracut` (rehearsed on Ubuntu, not on Fedora or openSUSE; Arch's `mkinitcpio` is not supported) |
| 🖥️ KDE Plasma, Xfce, others | ❌ No |

It was built and tested on an **Ubuntu 26.04 laptop** (GNOME 50.1, Wayland, Intel graphics, 1920×1080), and installed from scratch in a simulated Linux Mint user. A real Mint machine is next. Run `bash check.sh`: it changes nothing and tells you what you can expect.

---

## 🚀 Quick start

```bash
git clone https://github.com/Ren0X1/Liquid4GNOME.git
cd Liquid4GNOME
bash check.sh                          # read-only: what do I have?
sudo bash system.sh update packages    # up to date, and the programs it needs
bash install.sh                        # the look — no sudo
```

Log out, log back into **GNOME**, and give it 15 seconds. 🎉 Then, if you like it:

```bash
sudo bash system.sh login              # login screen
sudo bash system.sh boot               # boot splash
```

> 🤖 **Using Claude Code?** Open it in this folder and ask it to install everything: [`CLAUDE.md`](CLAUDE.md) is a complete guide for the agent, with the order, the checks and the traps already found.

---

## 📖 Full guide

### 1️⃣ Bring the system up to date
```bash
sudo bash system.sh update
```
Upgrades every package, Flatpak and snap, and **stops if the upgrade wants to remove something important**. Reboot if it says so.

> ⚠️ Moving to a new release is a separate step. On **Linux Mint** use `mintupgrade` ([official guide](https://linuxmint-user-guide.readthedocs.io/en/latest/upgrade-to-mint-27.html)), never `do-release-upgrade`. Make a Timeshift snapshot first.

### 2️⃣ Admin steps
| Command | What it does |
|---------|--------------|
| `system.sh dns` | Sets **1.1.1.1** and **8.8.8.8** on every saved network, and goes back by itself if names stop resolving |
| `system.sh update` | Upgrades everything installed |
| `system.sh packages` | Installs [`packages.txt`](packages.txt) — open it and delete what you do not want |
| `system.sh prism` | Installs [Prism Download Manager](https://github.com/FortoGraphy/prism-download-manager), after verifying its SHA-256 |
| `system.sh proton` | Windows programs without Steam: [umu-launcher](https://github.com/Open-Wine-Components/umu-launcher), after verifying its SHA-256, with [GE-Proton](https://github.com/GloriousEggroll/proton-ge-custom). `.exe` and `.msi` files open with a double click |
| `system.sh login` | Icons, logo and a different landscape on every boot on the login screen (GDM, or LightDM with slick-greeter) |
| `system.sh boot` | Boot splash with your logo, on `initramfs-tools` and `dracut`; checks that the new boot image has every driver your computer is using, or puts the old one back |
| `system.sh boot-check` | Changes nothing: tells you why the boot splash does not show |
| `system.sh cleanup` | `autoremove`, showing the list first |

You can chain them: `sudo bash system.sh dns update packages`.

### 3️⃣ The look
```bash
bash install.sh
```
Your previous settings, `.zshrc` and GTK styles are saved in `~/.local/share/liquid4gnome/backup/` the first time. GNOME only loads new extensions at login, so nothing disappears from your screen until you log out.

To use the new shell everywhere: `chsh -s $(command -v zsh)`.

### 🔄 Already installed? Only the fixes
```bash
git pull --ff-only && bash update.sh
```
Top bar, notch, window styles and icons, nothing else: no programs, no `sudo`, and the previous files are kept in `~/.local/share/liquid4gnome/backup/`. Log out and back in afterwards.

### 4️⃣ Make it yours
| What | How |
|------|-----|
| 🖼️ **Next wallpaper** | `~/.local/share/liquid4gnome/wallpapers.sh next` (`stop` keeps the current one, `start` resumes) |
| 📷 **Your own photos** | Drop `.jpg` files into `~/.local/share/backgrounds/Liquid4GNOME/` |
| 🌈 **RGB lights** | `~/.local/share/liquid4gnome/lights.sh start` (or `stop`). It needs [OpenRGB](https://openrgb.org) with its udev rules; it starts by itself on every login |
| ⏱️ **Interval** | `EVERY` (seconds) at the top of `wallpapers.sh`, then `wallpapers.sh start` |
| 🎨 **Logo and colour** | `python3 ~/.local/share/liquid4gnome/branding.py <distro>`, then `apply.sh` |
| 💧 **Glass** | Tint, blur and opacity live in `glass.sh`; run `apply.sh` afterwards |
| 🚢 **Dock** | The settings at the end of `liquid/dock-look.py`; the glass, `clara` and `oscura` in `liquid/glass.sh` |
| 🔤 **Language** | The notch, the app menu and the greeting are in Spanish: edit `extension.js` in `notch-mac@local` and `~/.config/fastfetch/config.jsonc` |

---

## 📁 Repository layout

```
Liquid4GNOME/
├── check.sh                     # 🔎 what this computer has (read-only)
├── install.sh                   # 🎨 the look, for your user
├── update.sh                    # 🔄 only the fixes, where it is already installed
├── system.sh                    # 🔧 admin steps: DNS, updates, programs, login, boot
├── cinnamon.sh                  # 🌿 reduced version for Cinnamon
├── uninstall.sh                 # ↩️ puts everything back
├── packages.txt                 # 📦 programs to install
├── CLAUDE.md                    # 🤖 guide for an AI agent
├── liquid/                      # 💧 settings, glass, branding, wallpapers, boot splash
├── extensions/notch-mac@local/  # 🕳️ the notch and the top bar (made for this project)
├── config/                      # 💻 prompt, zsh and greeting
├── wallpapers/                  # 🇪🇸 50 photos
├── liquid4gnome-bundle.tar.xz   # 📚 themes, icons, fonts and extensions by other authors
├── THIRD_PARTY.md               # 📜 who made what, and under which licence
└── extras/grub-cotas/           # 🗺️ optional GRUB theme, installed by hand
```

---

## 🧯 Troubleshooting

- **Nothing changed after installing** — log out and back in; GNOME loads extensions only at login. Then read `~/.local/share/liquid4gnome/first-login.log`.
- **The letters in the terminal are far apart** — that terminal was open before the font was installed. Close all its windows and open it again.
- **`NO VERSION FOR THIS GNOME`** — that extension does not support your GNOME version; get the right build from [extensions.gnome.org](https://extensions.gnome.org).
- **Two docks** — another dock extension is on. Run `~/.local/share/liquid4gnome/apply.sh`, which turns off the ones that clash, and log out.
- **The first terminal takes a few seconds** — Powerlevel10k downloads its Git helper once. After that it is instant.
- **`STOPPED: …`** in `system.sh` — it found something it did not like and changed nothing more; the message says what.
- **The boot splash does not show** — `git pull --ff-only`, then `sudo bash system.sh boot` and reboot. It fixes the usual reasons by itself: no `splash` in the kernel line, another theme forced in `plymouthd.conf`, a newer kernel without the theme, NVIDIA options. Still nothing? `sudo bash system.sh boot-check` changes nothing and marks with `BAD` what is wrong.
- **Something looks off** — try changes in a hidden desktop, without touching yours: `~/.local/share/liquid4gnome/preview.sh /tmp/test`.

---

## 🧹 Undoing everything

```bash
bash uninstall.sh                                      # your settings, as they were
sudo bash system.sh undo-login undo-boot undo-dns      # login screen, boot splash and DNS
```

---

## 📸 Credits

- 🖼️ Photos: [Wikimedia Commons](https://commons.wikimedia.org) contributors, listed below.
- 🎨 Theme and icons: [MacTahoe](https://github.com/vinceliuice/MacTahoe-gtk-theme) by vinceliuice.
- 🧩 Extensions: [Blur my Shell](https://github.com/aunetx/blur-my-shell), [Dash2Dock Animated](https://github.com/icedman/dash2dock-lite), [Logo Menu](https://github.com/Aryan20/Logomenu), [Just Perfection](https://gitlab.gnome.org/jrahmatzadeh/just-perfection), [Magic Lamp](https://github.com/hermes83/compiz-alike-magic-lamp-effect), [Rounded Window Corners](https://github.com/flexagoon/rounded-window-corners), [Date Menu Formatter](https://github.com/marcinjakubowski/date-menu-formatter), [AppIndicator](https://github.com/ubuntu/gnome-shell-extension-appindicator).
- 🔤 Fonts: [Inter](https://rsms.me/inter/) and [JetBrains Mono](https://www.jetbrains.com/lp/mono/) ([Nerd Fonts](https://www.nerdfonts.com) build), SIL OFL 1.1.

Everything by other authors, with its licence: **[THIRD_PARTY.md](THIRD_PARTY.md)**.

<details>
<summary>🇪🇸 <b>The 50 photos, one by one</b></summary>

Cropped to 16:9 and scaled to 2560×1440 (1920×1080 when the original is smaller); nothing else was changed. Each one keeps the licence of its original.

| # | Place | Author | Licence | Original |
|---|-------|--------|---------|----------|
| 01 | Els Encantats y Sant Maurici, Lleida | Abel Cerezuela Sanjulián | CC BY-SA 4.0 | [Commons](https://commons.wikimedia.org/wiki/File:Els_Encantats_i_l%27Estany_de_Sant_Maurici_entre_arbres.jpg) |
| 02 | Cascada en Ordesa, Huesca | Moahim | CC BY-SA 4.0 | [Commons](https://commons.wikimedia.org/wiki/File:WLE_-_2020_-_Parque_nacional_de_Ordesa_y_Monte_Perdido_-_04.jpg) |
| 03 | Cañón de Ordesa, Huesca | Moahim | CC BY-SA 4.0 | [Commons](https://commons.wikimedia.org/wiki/File:WLE_-_2020_-_Parque_nacional_de_Ordesa_y_Monte_Perdido_-_05.jpg) |
| 04 | Naranjo de Bulnes, Asturias | Falk2 | CC BY-SA 4.0 | [Commons](https://commons.wikimedia.org/wiki/File:J22_918_Naranjo_de_Bulnes.jpg) |
| 05 | Picos de Europa | Teseum | CC BY-SA 4.0 | [Commons](https://commons.wikimedia.org/wiki/File:Macizo_del_Corni%C3%B2n.jpg) |
| 06 | Castildetierra, Bardenas Reales, Navarra | Ant°AM | CC BY-SA 4.0 | [Commons](https://commons.wikimedia.org/wiki/File:Castildetierra_-_Summer_morning.jpg) |
| 07 | Los Hervideros, Lanzarote | H. Zell | CC BY-SA 3.0 | [Commons](https://commons.wikimedia.org/wiki/File:Coast_at_Los_Hervideros_-_Lanzarote_-_01.JPG) |
| 08 | Costa de Los Hervideros, Lanzarote | Luis Miguel Bugallo Sánchez (Lmbuga) | CC BY-SA 3.0 | [Commons](https://commons.wikimedia.org/wiki/File:Los_Hervideros_-_Lanzarote_-_LH02.jpg) |
| 09 | Charco de los Clicos, Lanzarote | Luis Miguel Bugallo Sánchez (Lmbuga) | CC BY-SA 3.0 | [Commons](https://commons.wikimedia.org/wiki/File:2011_-_El_Golfo_-_Charco_de_los_Clicos_-Lanzarote_-_G06.jpg) |
| 10 | Dunas de Maspalomas, Gran Canaria | Marc Ryckaert (MJJR) | CC BY 3.0 | [Commons](https://commons.wikimedia.org/wiki/File:GC_Dunas_de_Maspalomas_R08.jpg) |
| 11 | Cañones del Sil, Ribeira Sacra | SanchoPanzaXXI | CC BY-SA 3.0 | [Commons](https://commons.wikimedia.org/wiki/File:Mirador_de_Cabezoas_Ca%C3%B1on_del_Sil.jpg) |
| 12 | Arrecife de las Sirenas, Cabo de Gata, Almería | Martyn Thompson (Cabo de Gata Photography) | CC BY-SA 2.5 | [Commons](https://commons.wikimedia.org/wiki/File:Arrecife_de_las_Sirenas.jpg) |
| 13 | Cabo de Formentor, Mallorca | pjt56 | CC BY-SA 3.0 | [Commons](https://commons.wikimedia.org/wiki/File:CapFormentor-pjt2.jpg) |
| 14 | Aigüestortes, Lleida | Diliff | CC BY-SA 3.0 | [Commons](https://commons.wikimedia.org/wiki/File:Sant_Maurici_lake,_Aig%C3%BCestortes_i_Estany_de_Sant_Maurici_National_Park,_Spain_-_Diliff.jpg) |
| 15 | Mallos de Riglos, Huesca | Eigernordwand | CC BY-SA 3.0 | [Commons](https://commons.wikimedia.org/wiki/File:Mallos_Riglos_desde_Fils.JPG) |
| 16 | Peñón de Ifach, Calpe, Alicante | Diego Delso | CC BY-SA 4.0 | [Commons](https://commons.wikimedia.org/wiki/File:Pe%C3%B1%C3%B3n_de_Ifach,_Calpe,_Espa%C3%B1a,_2014-07-01,_DD_16.JPG) |
| 17 | Lagunas de Ruidera | Marcos Molina | CC BY-SA 4.0 | [Commons](https://commons.wikimedia.org/wiki/File:Panoramica_lagunas_ruidera.jpg) |
| 18 | Laguna Grande de Gredos, Ávila | Miguel Ángel Hontanilla Pozo | CC BY-SA 3.0 es | [Commons](https://commons.wikimedia.org/wiki/File:Reflejos_en_la_Laguna_Grande_de_Gredos.JPG) |
| 19 | Ciudad Encantada, Cuenca | Rafa Esteve | CC BY-SA 4.0 | [Commons](https://commons.wikimedia.org/wiki/File:Ciudad_Encantada_-_Martillo.jpg) |
| 20 | Cala Macarella, Menorca | Alejandro Muñoz Cabrisas | CC BY-SA 4.0 | [Commons](https://commons.wikimedia.org/wiki/File:Macarella_16.jpg) |
| 21 | Las Médulas, León | Anual | CC BY-SA 4.0 | [Commons](https://commons.wikimedia.org/wiki/File:Medulas_2018006.jpg) |
| 22 | Valle de Ordesa, Huesca | Heparina1985 | CC BY-SA 4.0 | [Commons](https://commons.wikimedia.org/wiki/File:Valley_of_Ordesa,_Ordesa_y_Monte_Perdido_National_Park,_Spain.jpg) |
| 23 | Playa de Bolonia, Cádiz | Anual | CC BY-SA 4.0 | [Commons](https://commons.wikimedia.org/wiki/File:Ensenada_de_Bolonia_2009003.jpg) |
| 24 | Lagos de Covadonga, Asturias | Pacodonderis | CC BY-SA 4.0 | [Commons](https://commons.wikimedia.org/wiki/File:LAGOS_DE_COVADONGA_5.jpg) |
| 25 | Timanfaya, Lanzarote | Andrés Nieto Porras | CC BY-SA 2.0 | [Commons](https://commons.wikimedia.org/wiki/File:Timanfaya_colors_-_25411490706.jpg) |
| 26 | San Juan de Gaztelugatxe, Bizkaia | Clementp.fr | CC BY-SA 4.0 | [Commons](https://commons.wikimedia.org/wiki/File:Gaztelugatxe_en_espagne.jpg) |
| 27 | Sierra Nevada, Granada | Lopezsuarez | CC0 | [Commons](https://commons.wikimedia.org/wiki/File:Sierra_Nevada_desde_el_embalse_del_Cubillas,_en_Atarfe_%28Granada%29.jpg) |
| 28 | Roque Nublo, Gran Canaria | MiljenkoSuljic | CC BY-SA 4.0 | [Commons](https://commons.wikimedia.org/wiki/File:Roque_Nublo_2024-12-14.jpg) |
| 29 | Las Médulas al atardecer, León | Rafael Ibáñez Fernández | CC BY-SA 3.0 | [Commons](https://commons.wikimedia.org/wiki/File:Panor%C3%A1mica_de_Las_M%C3%A9dulas.jpg) |
| 30 | Islas Cíes, Pontevedra | Henrique Pereira | CC BY-SA 3.0 | [Commons](https://commons.wikimedia.org/wiki/File:Illas_Cies_Praia.jpg) |
| 31 | Vall de Núria, Girona | Canaan | CC BY-SA 4.0 | [Commons](https://commons.wikimedia.org/wiki/File:Nuria13.jpg) |
| 32 | Zumaia, Gipuzkoa | https://www.flickr.com/people/frescotours/ | CC BY 2.0 | [Commons](https://commons.wikimedia.org/wiki/File:Zumaiaren_ikuspegi_orokorra.jpg) |
| 33 | Zahara de la Sierra, Cádiz | Lesamourai at English Wikipedia | Public domain | [Commons](https://commons.wikimedia.org/wiki/File:Alcazaba_and_Town_%281%29.jpg) |
| 34 | Salto del Gitano, Monfragüe, Cáceres | Alonso de Mendoza | CC BY-SA 3.0 | [Commons](https://commons.wikimedia.org/wiki/File:Salto_del_Gitano,_Parque_Nacional_de_Monfrag%C3%BCe.jpg) |
| 35 | Somiedo, Asturias | ALusitana | CC BY-SA 3.0 es | [Commons](https://commons.wikimedia.org/wiki/File:2009Somiedo_%287%29.JPG) |
| 36 | Desierto de Tabernas, Almería | Dgalan | CC BY-SA 4.0 | [Commons](https://commons.wikimedia.org/wiki/File:Amanecer_en_el_desierto.jpg) |
| 37 | Roque de Agando, La Gomera | dronepicr | CC BY 2.0 | [Commons](https://commons.wikimedia.org/wiki/File:View_from_Mirador_Del_Morro_De_Agando_observation_deck_to_Roque_de_Agando_and_the_Garajonay_National_Park_on_La_Gomera,_Spain_%2848293692201%29.jpg) |
| 38 | Ordesa y Monte Perdido, Huesca | Moahim | CC BY-SA 4.0 | [Commons](https://commons.wikimedia.org/wiki/File:WLE_-_2020_-_Parque_nacional_de_Ordesa_y_Monte_Perdido_-_01.jpg) |
| 39 | Montañas del Fuego, Lanzarote | MiljenkoSuljic | CC BY-SA 4.0 | [Commons](https://commons.wikimedia.org/wiki/File:Timanfaya_National_Park_landscape.jpg) |
| 40 | Bosque de Garajonay, La Gomera | Diego Delso | CC BY-SA 3.0 | [Commons](https://commons.wikimedia.org/wiki/File:Bosque_Encantado,_Parque_nacional_de_Garajonay,_La_Gomera,_Espa%C3%B1a,_2012-12-14,_DD_16.jpg) |
| 41 | Costa de A Coruña | Diego Delso | CC BY-SA 4.0 | [Commons](https://commons.wikimedia.org/wiki/File:Costa_de_La_Coru%C3%B1a,_Espa%C3%B1a,_2015-09-25,_DD_09.JPG) |
| 42 | La Fuentona, Soria | Diego Delso | CC BY-SA 4.0 | [Commons](https://commons.wikimedia.org/wiki/File:La_Fuentona,_Muriel_de_la_Fuente,_Soria,_Espa%C3%B1a,_2021-08-28,_DD_42.jpg) |
| 43 | El Teide desde Anaga, Tenerife | Diego Delso | CC BY-SA 4.0 | [Commons](https://commons.wikimedia.org/wiki/File:Parque_rural_de_Anaga,_Tenerife,_Espa%C3%B1a,_2022-01-09,_DD_69-71_HDR.jpg) |
| 44 | Embalse de la Tranquera, Zaragoza | Diego Delso | CC BY-SA 4.0 | [Commons](https://commons.wikimedia.org/wiki/File:Embalse_de_la_Tranquera,_Zaragoza,_Espa%C3%B1a,_2015-01-08,_DD_31-33_HDR.JPG) |
| 45 | Cascadas de la Tobería, Álava | Basotxerri | CC BY-SA 4.0 | [Commons](https://commons.wikimedia.org/wiki/File:Andoin_-_Cascadas_de_la_Tober%C3%ADa_-BT-_08.jpg) |
| 46 | Nuévalos de noche, Zaragoza | Diego Delso | CC BY-SA 4.0 | [Commons](https://commons.wikimedia.org/wiki/File:Vista_de_Nu%C3%A9valos,_Zaragoza,_Espa%C3%B1a,_2015-01-08,_DD_19-21_HDR.JPG) |
| 47 | El Teide, Tenerife | Flocci Nivis | CC BY-SA 4.0 | [Commons](https://commons.wikimedia.org/wiki/File:20250708_Teide_01.jpg) |
| 48 | Montañas de Sicasumbre, Fuerteventura | Dietmar Rabich | CC BY-SA 4.0 | [Commons](https://commons.wikimedia.org/wiki/File:Pajara_%28Fuerteventura,_Spain%29,_Mirador_Astron%C3%B3mico_de_Sicasumbre,_Ausblick_--_2025_--_7134.jpg) |
| 49 | Mirador de Chío, Tenerife | Dietmar Rabich | CC BY-SA 4.0 | [Commons](https://commons.wikimedia.org/wiki/File:Gu%C3%ADa_de_Isora_%28Tenerife,_Spain%29,_Mirador_de_Chio_--_2026_--_5466.jpg) |
| 50 | Sierra de Andía, Navarra | Basotxerri | CC BY-SA 4.0 | [Commons](https://commons.wikimedia.org/wiki/File:Lizarraga_-_Saratsa_-_Paisaje_02.jpg) |

</details>

---

> ⚠️ `system.sh boot` rebuilds your boot image. It keeps a copy and checks the result, but have a live USB at hand, as with any change to the boot process.
>
> Not affiliated with Apple, GNOME, Canonical or Linux Mint. Distro logos belong to their projects.
>
> 🛠️ **Liquid4GNOME** by [Ren0X1](https://github.com/Ren0X1).
