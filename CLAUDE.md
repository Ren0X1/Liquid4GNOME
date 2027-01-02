# Installing Liquid4GNOME: guide for the agent

You are setting up this look on someone's computer. It was designed and tuned on an Ubuntu 26.04 laptop (GNOME Shell 50.1, Wayland, 1920×1080, Intel graphics) and this repository carries it to other machines, first of all a **desktop PC with Linux Mint**, where the owner believes they installed GNOME. Speak **Spanish** to the owner: informal, short, clear, and honest about what you have not checked.

## What the owner asked for

1. **Everything up to date before anything else**, including the release upgrade if there is one.
2. DNS `1.1.1.1` and `8.8.8.8` on every network.
3. The whole look: glass menus and terminal, dock that magnifies, notch, top bar that turns opaque when windows are open, icons, lock screen, login screen, boot splash.
4. **The logo of the distro that is running.** On Mint, Mint's; never Ubuntu's, never Apple's. `branding.py` handles it.
5. The programs in `packages.txt` plus Prism, and **VLC as the default for all video and audio**. No Rhythmbox in the dock.
6. The 50 wallpapers of Spain, changing at random every 5 minutes, in a different order on every start.
7. Desktop, Downloads, Documents, Pictures, Music and Videos pinned in Files, like in Windows.

## Order of work

Run each step, read its output, and go on only if it worked. Every script stops by itself with `STOPPED:` and says why.

| # | Step | Command |
|---|------|---------|
| 1 | Look at the machine (read-only) | `bash check.sh` |
| 2 | Snapshot | `sudo timeshift --create --comments "before Liquid4GNOME"` (install and configure `timeshift` first if needed) |
| 3 | DNS | `sudo bash system.sh dns` |
| 4 | Update | `sudo bash system.sh update`, reboot if it says so |
| 5 | Release upgrade | see below, then reboot and run step 4 again |
| 6 | Programs | `sudo bash system.sh packages prism proton` |
| 7 | The look | `bash install.sh` (**no sudo**) |
| 8 | Shell | `chsh -s "$(command -v zsh)"` if the login shell is not zsh |
| 9 | Log out, log into the **GNOME** session, wait 15 s | then read `~/.local/share/liquid4gnome/first-login.log` |
| 10 | Login screen | `sudo bash system.sh login` |
| 11 | Boot splash | `sudo bash system.sh boot`, last of all |

Before you reboot or log out, save your place: tell the owner how to come back (`claude -c` in this folder). If other systems are installed, remind them which entry to pick in the boot menu.

`sudo` may ask for a password you cannot type. `pkexec bash "$PWD/system.sh" STEP` opens a password window for the owner instead and works the same.

### Programs

`system.sh packages` installs everything in `packages.txt` that the repositories have, and prints what they do not (`NOT IN THE REPOS HERE`). For those, look for the official package or the Flatpak of the same program, tell the owner where it comes from, and ask first. On Mint 22.x expect `fastfetch` and `resources` to be missing.

`system.sh prism` installs **Prism Download Manager** 1.4.5 from its [GitHub releases](https://github.com/FortoGraphy/prism-download-manager/releases), only if the SHA-256 matches the file that was checked. It is a young project (October 2026) with no independent audit that we know of; the owner knows and wants it. Then:

- Open it once as the owner (`setsid prism >/dev/null 2>&1 &`) and check that its window appears.
- It starts with the session (`~/.config/autostart/Prism.desktop`, which `install.sh` makes sure is there): the owner wants it that way.
- If a newer version is out, take the `.deb` from the same page, compare it with the checksum published there, and update both in `system.sh`.

`system.sh proton` installs **umu-launcher** 1.4.4 (Proton instead of Wine, no Steam needed; Ubuntu 24.04 and 26.04 bases, only if the SHA-256 matches). `liquid/proton.sh` makes `.exe` and `.msi` files open with it. The first program downloads GE-Proton and its runtime, more than 700 MB: run `~/.local/share/liquid4gnome/proton.sh wineboot` once so the owner does not have to wait. The Windows disk is in `~/Games/umu/umu-default`.

The owner browses with **Brave**. If it is missing, offer to install it from [Brave's own repository](https://brave.com/linux/); `apply.sh` pins it in the dock by itself.

VLC as the default for everything: `~/.local/share/liquid4gnome/vlc-default.sh` (`install.sh` already runs it; run it again if VLC was installed later). Check with `xdg-mime query default video/mp4` and `audio/mpeg`.

### Release upgrade on Linux Mint

**Never use `do-release-upgrade` on Mint**: it is Ubuntu's tool. Mint has its own, `mintupgrade`. As of 30 December 2026 the latest version is Mint 27 (December 2026, Ubuntu 26.04 base, long-term support). The [official guide](https://linuxmint-user-guide.readthedocs.io/en/latest/upgrade-to-mint-27.html) only covers **22.3 → 27**; read it, it may have changed:

```bash
apt update
apt install mintupgrade      # must be 2026.12.17.1 or later; if older, wait or switch to packages.linuxmint.com
sudo mintupgrade             # graphical, asks for a snapshot, can take several hours
apt remove mintupgrade       # after it succeeds, then reboot
```

- Older 22.x releases reach 22.3 first through Update Manager (*Edit → Upgrade to…*).
- The guide **says nothing about GNOME on Mint**; Mint ships Cinnamon, Xfce and MATE. Tell the owner before you start, read the list of packages to be removed, and check afterwards that `gnome-shell`, the GNOME session and the display manager are still there. `mintupgrade` may ask to remove packages that do not come from Mint or Ubuntu.
- It is a big change with the owner's data on the disk: get a clear yes, and do not start without a snapshot. Suggest a copy of their files too, since Timeshift leaves the home folder out by default.
- On Ubuntu itself, `do-release-upgrade` is the right tool. On other distros, use theirs.

## Which route

`check.sh` prints it on the last line.

- **GNOME 50**: everything here was made for it. Expected result: the screenshots in `docs/screenshots/`.
- **GNOME, another version** (Mint 22.x has 46): `install.sh` leaves out the extensions that do not fit and lists them. For each one, fetch the build for that version from extensions.gnome.org (`https://extensions.gnome.org/extension-info/?uuid=UUID&shell_version=NN` returns its `download_url`). `notch-mac@local` is ours: add the version to its `metadata.json` only **after** testing it with `preview.sh`; the API it uses (`St.BoxLayout` with `orientation`, `quickSettings`) changed over the years. The `gnome-shell` part of the MacTahoe theme is also specific to the version; rebuild it with the [upstream installer](https://github.com/vinceliuice/MacTahoe-gtk-theme) if menus look broken. Upgrading the system first is the easy way out of all this.
- **Cinnamon**: GNOME extensions do not run there, so there is no notch and no refracting glass. `install.sh` calls `cinnamon.sh` by itself, which sets themes, icons, fonts, terminal and wallpapers. It has **never been run on a real Cinnamon**. Tell the owner what they will be missing and offer the GNOME session as the alternative; do not install a desktop without asking.

## What has been tested, and what has not

- Tested on the Ubuntu laptop: the look itself, menus, lock screen, dock, notch, terminal, boot image integrity.
- Tested as a brand-new simulated user claiming to be Linux Mint, in a hidden GNOME 50 session: `install.sh`, running it twice, Mint's branding, pinned folders, VLC, wallpaper rotation.
- Tested on a real desktop PC with Mint 27 (upgraded from 22.3 with `mintupgrade`), GTX 1060 with driver 580, one 1920×1080 screen: `packages`, `prism`, `login` with GDM, `boot`, `install.sh` and the whole look on GNOME 50. Mint has no GNOME of its own: `apt install gnome-session gnome-shell gdm3 gnome-control-center nautilus gnome-terminal xdg-desktop-portal-gnome`, and make GDM the display manager, because the GNOME lock screen does not work with LightDM.
- **Not tested on a real Mint**: `system.sh dns` and `update`, LightDM, Cinnamon, AMD graphics, more than one monitor, screens other than 1920×1080. Read the script before running it, and check each result yourself.

## Traps already found

- **Extensions load only at login.** `install.sh` leaves a one-time autostart that applies the rest on the next login. Do not turn off a dock or a panel while its replacement cannot load yet: the owner is left with nothing on screen and will not like it.
- **Letters far apart in the terminal** mean that the running terminal does not know the font that was just installed. Close every terminal window, or log out.
- **Boot splash not showing**: `sudo bash system.sh boot-check` is read-only, run it first and after the reboot; each `BAD` line is a reason. Two causes were found on the Mint PC (BIOS, NVIDIA) by booting its own image in `qemu` with `plymouth.debug`, where `boot-check` had said `ok` to everything: (1) the theme had no `lock.png`, and `two-step` shows **nothing** without `lock.png`, `entry.png` and `bullet.png`, even if no disk asks for a password; `liquid/boot/make.py` draws it now; (2) Plymouth refuses the early screen at 640x480, 800x600 and 1024x768 until `DeviceTimeout` (8 s), so `boot` sets it to 0.5 when there is an early screen. Both are checked in `boot` and `boot-check`. The owner confirmed on 2027-01-02 that the logo shows on that PC on a real boot. After `git pull`, run `update.sh` and then `system.sh boot`.
- Notch: a floating island, only on laptops, by the chassis type of the board (`_esPortatil`), and only while there is something to show: music, low battery, and the battery percentage for as long as it is charging (not when full or waiting at a charge limit). No fake camera: the owner does not want one. To try it on a desktop, make `_esPortatil` return `true` in the installed copy and run `preview.sh` with a fake MPRIS player. On a desktop the same extension still gives the window buttons, the bar colours, the app name and the glass of the dock.
- Dock: `liquid/dock-look.py` (run by `glass.sh`) sets the sizes and patches `animator.js`, `dock.js`, `timer.js` and `dockItems.js` of Dash2Dock: springs driven by the screen's frame clock, steady names, centred box. The untouched files stay beside them as `*.original`. An update of that extension undoes it: run `update.sh` again. If it says the version is different, that file is left as it was: read the new one and adapt the patch. The glass is the lens of Blur my Shell (`render/dynamic_surface.js`), attached by `notch-mac@local` (`_mirarGota`) with `pipeline_gota_clara` or `pipeline_gota_oscura`, by the light or dark mode of the system. Without Blur my Shell there is a plain translucent background. New settings show at once but new code only after login, so the dock can look half changed until then.
- Glass everywhere: `pipeline_cristal` (dark) and `pipeline_cristal_claro` (light) in `liquid/glass.sh`, chosen by Blur my Shell with the system mode, cover menus, quick settings and their submenus (Wi-Fi, Bluetooth, power), calendar, notices, volume, dialogs, window switcher, screenshot bar and app folders. Text colours for each mode are in `stylesheet.css` under `.modo-claro` and `.modo-oscuro`: after changing the glass, check both modes, and the light one over a white wallpaper. Menus inside programs are drawn by GTK and the desktop cannot bend what is behind them: they only copy the shape and the rim.
- Desktop widgets: `widget.js` of `notch-mac@local`, a stack with two pages (system, weather) that changes **only with its small button**; the owner does not want wheel or drag, so it is not changed by accident. It is painted under the windows, and because the desktop icons window covers it, the click is taken by an invisible button above, off while a window is over it. It stops measuring when a window covers it. Settings: `~/.config/liquid4gnome/widget.json` (`mostrar`, `lado`, `pagina`, `ciudad`). The weather page asks nothing to the internet until it is opened: Open-Meteo for the forecast (its credit, which its licence asks for, is in the README; the owner does not want it on the widget) and, without `ciudad`, GeoJS for the approximate area. On laptops `nvidia-smi` is not called, because it would keep the card awake.
- Terminal glass: Blur my Shell must use live blur (`static-blur false`). With static blur the terminal shows the wallpaper even with a window behind it.
- RGB lights: `lights.sh start`, only if the owner has RGB devices and wants it. Tested with a SteelSeries Apex M750 and a Rival 600 on the OpenRGB Flatpak. The server looks for devices once, and at login it can start before it is allowed to open them: `lights.py` remembers the devices and restarts it if one is missing. The Rival 600 ignores the colours OpenRGB sends, so `lights.py` writes to it directly, with the same bytes as `rivalcfg` and without saving. Log: `journalctl --user -u liquid4gnome-lights`.
- Desktop icons: `ding@rastersoft.com`, from the package `gnome-shell-ubuntu-extensions` (Ubuntu 26.04 base). `dock.py` turns it on if it is installed. The same package brings `ubuntu-dock` and others: outside the Ubuntu session they stay off, leave them that way.
- Maximised windows: `notch-mac@local` shows the three window buttons on the top bar and `liquid/glass.sh` hides the window's own ones. Programs that draw their own buttons (Chrome, Brave, Electron, Thunderbird, Firefox on Ubuntu) keep them and get none on the bar; Firefox on Mint uses the system title bar (`inTitlebar=0` in its `distribution.ini`) and X11 programs such as VLC get theirs from GNOME, so those do. After touching `_conBotones`, check Firefox, Chrome, VLC and the terminal maximised: each must show its buttons exactly once. They go together: `glass.sh` leaves them alone when the extension is not installed, but in a Cinnamon session of a user who has both, maximised GTK windows show no buttons; double click on the bar or `Super+↓` restores them.
- On a computer that already has the look, bring only the fixes with `git pull --ff-only && bash update.sh`, not `install.sh`. If the owner changed `glass.sh` there, compare it with the copy in `backup/update-*` first.
- CSS that competes with Blur my Shell must live in `notch-mac@local/stylesheet.css`: extension stylesheets win over the theme.
- The user theme is switched off on the lock screen. That is why the notch extension also runs in `unlock-dialog` and styles the big clock.
- Dash2Dock Animated and the magic lamp effect fight over minimising unless `lamp-app-animation` is `true`. `apply.sh` sets it.
- After changing the host name, Brave can believe its profile is in use on another computer (`SingletonLock`). Leave the host name alone unless asked.
- On a desktop PC there is no battery: the battery line of the greeting and of the notch simply do not appear. If something looks odd there, check it first.
- Wikimedia limits downloads. The photos are already in the repository; there is nothing to fetch.
- `~/.zshrc` is replaced. The previous one is in `~/.local/share/liquid4gnome/backup/.zshrc`: bring over the owner's own aliases and paths.

## How to check your work

- `~/.local/share/liquid4gnome/preview.sh DIR` starts a **hidden GNOME session** with the current settings and leaves `DIR/desktop.png`. Put a `DIR/steps.sh` there to open things: `shot NAME` takes a picture, `ev "JS"` runs code in the shell. Use it to try changes without touching what the owner is looking at.
- `python3 ~/.local/share/liquid4gnome/screenshot.py FILE.png` captures the real screen. Look at the result before you say something is fine.
- `journalctl --user -b | grep -A3 'JS ERROR'` for extension errors.
- Go through the menus, Files, Settings, the terminal, the lock screen, and a maximised window.

## Rules

- **Do not touch GRUB**, the default system in the boot menu, partitions or firmware. The one exception is `system.sh boot`: if the kernel line has no `splash`, it adds the word in `/etc/default/grub.d/95-liquid4gnome.cfg` and puts the old menu back if an entry is lost. `extras/grub-cotas` is there only in case the owner asks for it.
- Ask before removing programs or extensions the owner installed, and before `system.sh cleanup`: it lists what it would remove, read it.
- Nothing personal goes into this repository: it is public.
- To undo: `bash uninstall.sh`, and `sudo bash system.sh undo-login undo-boot undo-dns`.
- When you finish, tell the owner in plain Spanish what is done, what you could not check, and what to look at.
