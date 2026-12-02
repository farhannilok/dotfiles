# yonko

My Hyprland setup: minimal, monotone, easy on the eyes and light on the
machine. Built from scratch on top of the stock config, with a light and a dark
theme that switch everything at once.

> Work in progress.

- **Target:** Ubuntu 26.04, Fedora 45, Arch; Hyprland 0.57 (Lua config,
  `hyprland.lua`). One `./install.sh` on a fresh install gives the whole setup.
- **Light on resources:** no blur on windows, opaque windows, no shadows, short
  animations, plain background color, event-driven bar modules, no
  always-running launcher daemon.

## Components

| Role            | Tool                                   |
| --------------- | -------------------------------------- |
| Compositor      | Hyprland                               |
| Bar             | Waybar                                 |
| Launcher, menus | rofi (+ qalc calculator, rofimoji)     |
| Terminal        | kitty                                  |
| Notifications   | mako                                   |
| Lock / idle     | hyprlock / hypridle                    |
| Screenshots     | grim + slurp, swappy (annotate), hyprpicker, tesseract (OCR) |
| Clipboard       | cliphist + wl-clipboard                |
| Wallpaper       | hyprpaper + `hypr-wallpaper` (picker, cross-fade) |
| Shell           | zsh + Starship (autosuggestions, syntax highlighting) |
| File manager    | Nautilus                               |
| Bluetooth       | bluetui (in kitty)                     |
| Browser         | Chromium (optional)                    |
| Login           | auto-login on tty1 → hyprlock (optional) |
| Themes          | `hypr-theme` (light / dark / tokyo-night) |

## Keybindings

`SUPER` is the Windows key. **SUPER + K** shows all of these in a searchable
cheat sheet, read live from Hyprland (`hypr-keys`; `hypr-keys --print` in a
terminal).

| Keys | Action |
| --- | --- |
| **Apps** | |
| SUPER + SPACE | app launcher |
| SUPER + Enter | terminal (kitty) |
| SUPER + SHIFT + Enter | drop-down terminal (toggle; keeps its session) |
| SUPER + E | file manager (Nautilus) |
| SUPER + SHIFT + B | browser (Chromium, else your default) |
| SUPER + W | wallpaper picker (preview, Enter applies with a fade) |
| SUPER + = | calculator |
| SUPER + . | emoji / symbols |
| SUPER + SHIFT + V | clipboard history |
| SUPER + SHIFT + C | color picker (copies the hex code) |
| SUPER + K | keybinding cheat sheet |
| **Windows** | |
| SUPER + Q | close window |
| SUPER + V | toggle floating |
| SUPER + P | pseudo-tile |
| SUPER + J | toggle split direction |
| SUPER + arrows | move focus |
| SUPER + SHIFT + arrows | swap the window with its neighbour (also across monitors) |
| SUPER + Tab | window switcher (all workspaces) |
| SUPER + drag left / right mouse | move (drop on another window to swap) / resize window |
| **Workspaces** | |
| SUPER + 1…0 | go to workspace |
| SUPER + SHIFT + 1…0 | move window to workspace |
| CTRL + ALT + ← / → | previous / next workspace on this monitor (wraps) |
| CTRL + ALT + SHIFT + ← / → | carry the focused window to the previous / next workspace |
| SUPER + scroll | next / previous workspace |
| SUPER + S | show / hide the scratchpad |
| SUPER + ALT + S | move window to the scratchpad |
| **Screenshots** | |
| SUPER + SHIFT + S, or Print | area (drag to select) |
| SHIFT + Print | current monitor |
| CTRL + Print | active window |
| SUPER + Print | screenshot menu (with 3 s / 5 s delays) |
| SUPER + SHIFT + X | copy the **text** in an area (OCR) |
| **Notifications** | |
| SUPER + N | dismiss newest |
| SUPER + SHIFT + N | dismiss all |
| SUPER + CTRL + N | bring back the last one |
| SUPER + ALT + N | do not disturb |
| **System** | |
| SUPER + L | lock screen |
| SUPER + Escape | power menu (lock, log out, restart, shut down) |
| SUPER + M | exit Hyprland |
| SUPER + SHIFT + T | switch light / dark theme |
| SUPER + SHIFT + R | reload all configs |
| Media keys | volume, mic mute, brightness, play / pause / next / previous |

## Install

```sh
git clone git@github.com:ahmdsabbir/yonko.git ~/yonko
cd ~/yonko
./install.sh --dry-run   # preview
./install.sh
```

`install.sh`:

1. Asks which distro you're on (the detected one is preselected), then three
   questions: boot straight to the lock screen, install Chromium, make zsh your
   login shell (all default to yes).
2. Installs anything missing from `packages.<distro>.txt`, without
   recommended/weak extras, so only what the desktop uses ends up installed.
3. Downloads what the distro doesn't package, only if still missing:
   JetBrainsMono Nerd Font (`~/.local/share/fonts`), and starship, bluetui,
   pulsemixer (`~/.local/bin`). Versions are pinned at the top of `install.sh`.
4. Removes leftover links to files that were deleted from the repo, moves any
   existing file that would block a link to `<file>.bak.<timestamp>`, and
   symlinks every package into `$HOME` with [GNU Stow](https://www.gnu.org/software/stow/).
5. Generates the active theme's color files (`hypr-theme apply`), sets the
   monospace font, enables Bluetooth (and NetworkManager if no other network
   service runs).
6. Sets the login shell and boot-to-lock-screen if chosen (see
   [Boot to the lock screen](#boot-to-the-lock-screen-optional-no-login-manager)).
7. Reloads everything (`hypr-reload`) when run inside Hyprland.

It is safe to re-run, and records every change in
`~/.local/state/yonko/changes.log` so `uninstall.sh` can undo it.

| Option           | Effect                                               |
| ---------------- | ---------------------------------------------------- |
| `--dry-run`      | show what would happen, change nothing               |
| `--distro NAME`  | `ubuntu`, `arch`, `fedora` or `none`; skips the menu |
| `--no-packages`  | same as `--distro none`: only link dotfiles          |
| `--yes`          | answer every question with its default               |
| `--no-boot-lock` | keep your current login screen                       |
| `--no-chromium`  | don't install Chromium                               |
| `--no-shell`     | don't change the login shell                         |
| `<pkg> ...`      | link only these packages (e.g. `hypr`)               |

| Distro | Packages | Extra repository |
| ------ | -------- | ---------------- |
| Ubuntu | [`packages.ubuntu.txt`](packages.ubuntu.txt) (`apt --no-install-recommends`) | `ppa:cppiber/hyprland`; Chromium from `ppa:xtradeb/apps` (pinned: only Chromium) |
| Fedora | [`packages.fedora.txt`](packages.fedora.txt) (`dnf --setopt=install_weak_deps=False`) | COPR `sdegler/hyprland` |
| Arch   | [`packages.arch.txt`](packages.arch.txt) (`pacman -Syu --needed`) | none |

To add a distro: create `packages.<id>.txt` and an `install_packages_<id>`
function in `install.sh` (and the matching removal in `uninstall.sh`).

**Shell:** `~/.zshrc`, `~/.zprofile` and `~/.config/starship.toml` come from
the `zsh` package (plain zsh, no framework). Put machine-specific lines (nvm,
cargo, work aliases...) in `~/.zshrc.local` / `~/.zprofile.local`; they are
loaded at the end.

### Re-linking

Configs are symlinks into the repo, so editing `~/.config/...` edits the repo.
New files inside a folder that is linked as a whole (e.g.
`~/.config/hypr/modules`, `~/.config/hypr/themes`) appear immediately. Run
`./install.sh --distro none` after adding:

- a new file or folder directly under `~/.config/<app>/`
- a new script in `bin/.local/bin/` (`~/.local/bin` holds other tools, so each
  script is linked individually)

## Uninstall

```sh
./uninstall.sh --dry-run   # preview
./uninstall.sh
```

Reverts exactly what `install.sh` recorded, newest first: removes the generated
theme files, removes symlinks that point into this repo (nothing else), moves
backed-up files back, removes folders it created (if empty), and purges the
packages it installed plus the PPA it added (apt asks first). Packages you had
before are never touched.

| Option            | Effect                                   |
| ----------------- | ---------------------------------------- |
| `--dry-run`       | show what would happen, change nothing   |
| `--keep-packages` | leave packages and the PPA installed     |
| `--yes`           | don't ask before removing packages       |

Kept packages stay in the log so a later run can remove them. Without a log
(e.g. linked by hand) it only removes the repo symlinks and restores the newest
`<file>.bak.*`. Not reverted: the GTK color scheme (`gsettings`), which Hyprland
sets at login.

## Waybar

Transparent bar of flat pills, 6 px rounding. Modules react to events or poll
rarely; no custom scripts run in the background.

**Left:** workspace pills, then the tray.

- Workspaces are assigned automatically, **3 per monitor, numbered left to
  right** (one monitor: 1-3; two: 1-3 | 4-6; three: 1-3 | 4-6 | 7-9). Plugging
  a monitor in or out re-assigns them; each bar shows its own monitor's three.
- Shading: the active workspace is the wider, strongest pill; workspaces with
  apps are solid; empty ones are faint.
- The tray shows app icons (Chrome, Slack, Solaar, ...) and hides when empty.

**Right:**

| Pill | Shows | Click | Scroll | Right-click |
| --- | --- | --- | --- | --- |
| Privacy | only while the mic or screen sharing is in use | — | — | — |
| CPU / RAM | `20% 󰻠  32% 󰍛` in one pill; a value's half darkens above 85% / 80% | btop | — | — |
| Media | `󰏤` / `󰐊` while something plays (hover: title); hidden otherwise | play / pause | — | next (middle-click: previous) |
| Volume | `60% 󰕾` | mute | ±5% | mixer (pulsemixer) |
| Mic | `27% 󰍬` | mute | ±5% | mixer (pulsemixer) |
| Network | Wi-Fi name + signal, or 󰈀 on Ethernet | Wi-Fi menu | — | network settings (nmtui) |
| Internet | `󰖟` online, else `limited` / `login` / `offline` (checked every 30 s) | re-check; opens the login page on captive portals | — | — |
| Battery | laptops only | — | — | — |
| Clock | `24/11 10:59` | — | — | — (hover: calendar) |
| Clipboard | `󰅌` | clipboard history | — | — |
| Notifications | `󰂚`, or `󰂛` in do-not-disturb | do not disturb | — | dismiss all (middle-click: show last) |
| Power | `󰐥` | power modal (see below) | — | — |

The Wi-Fi menu (`hypr-wifi`) lists nearby networks, strongest first: pick one
to connect (a password is asked only for new secured networks), or disconnect,
rescan, or turn Wi-Fi on/off. The mixer, nmtui and btop open in kitty as
centered floating windows.

**Power modal** (power icon, or SUPER + Escape): four big buttons over the
blurred backdrop, with your user name and uptime on top. Click, use the arrows +
Enter, or press a letter: **L** lock, **E** log out, **R** restart, **S** shut
down. Log out / restart / shut down then ask in the same style, with Cancel
preselected: Enter on the action or **Y** confirms, **N** or Esc cancels
(`hypr-power`, `rofi/power.rasi`).

## Launcher and menus

rofi, styled after the "hyprink monotone" launcher: a centered 764 px panel
with 80 px rows, big icons, a solid selected row, over a lightly blurred
backdrop. It runs only while open.

- **Apps** (SUPER + SPACE): most-used first; terminal apps open in kitty.
- **Calculator** (SUPER + =, `hypr-calc`, qalc): type, Enter to calculate,
  Enter on the result to copy it. E.g. `2^10`, `15% * 80`, `5 km to mi`,
  `90 min to h`, `100 fahrenheit to celsius`, `50 USD to EUR` (offline rates),
  `now + 3 days`.
- **Emoji / symbols** (SUPER + .): Enter copies.
- **Window switcher** (SUPER + Tab, `hypr-windows`): every window, most recent
  first, with app icons.
- **Clipboard history** (SUPER + SHIFT + V or the Waybar icon,
  `hypr-clipboard`): Enter copies again, Shift + Delete removes an entry,
  `hypr-clipboard --clear` wipes it all.
- **Power modal** (SUPER + Escape or the Waybar power icon, `hypr-power menu`):
  see Waybar above.

## Notifications

mako: top-right pop-ups in the theme's colors (small app name, bold title,
body, icon). Low urgency is faint and leaves after 3 s, normal after 5 s,
critical has a red border and stays. Repeats from the same app are grouped with
a count; at most 4 visible; the last 20 are kept.

Mouse: left-click runs the notification's action, right-click dismisses it,
middle-click dismisses all. Do-not-disturb hides everything except critical
ones. Try it: `notify-send "Hello" "This is a test"`.

## Screenshots

`hypr-screenshot` saves to `~/Pictures/Screenshots` **and** copies to the
clipboard. A notification shows a thumbnail: click it to annotate in swappy
(arrows, boxes, text, blur), or choose "Open". While selecting an area the
screen is frozen, so menus and tooltips stay put; Esc cancels.

**Copy text from the screen** (SUPER + SHIFT + X): drag over any text (an
image, a video, an error dialog, a PDF that won't let you select) and the
text lands in the clipboard; nothing is saved. Uses tesseract (English); only
runs while you use it (about 1 s).

From a terminal: `hypr-screenshot area|screen|window|all|text [--delay N]`.

## Wallpaper

SUPER + W opens a grid of thumbnails (`hypr-wallpaper pick`). **Put your
wallpapers in `~/Pictures/Wallpapers`** (jpg, png, webp); they show up the next
time you open the picker. The repo's bundled images (`wallpapers/` package →
`~/.local/share/yonko/wallpapers`) are added too, unless you already have one
with the same name (`1-winding-road.webp` and `winding-road.jpg` count as the
same). Enter applies the highlighted
one with a cross-fade; Esc keeps the current one. The choice is remembered
(`~/.local/state/yonko/wallpaper`) and restored at login.

hyprpaper draws the wallpaper. It has no transitions, so `hypr-wallpaper set`
fades the new image in on a layer just above the wallpaper (below all
windows), switches hyprpaper underneath, then removes the layer. Without
hyprpaper it falls back to awww.

## Lock screen and idle

hyprlock: flat background, large light-weight clock, date, and a password
field whose border shows what's happening (darker while checking, red on a
wrong password, amber with Caps Lock on). Nothing renders behind it.

hypridle, started with Hyprland:

| After  | Action                               |
| ------ | ------------------------------------ |
| 9 min  | dim backlight (laptops only)         |
| 10 min | lock                                 |
| 11 min | screens off (back on with any input) |

Video playback pauses the timer. Suspend is off by default (commented out in
`hypridle.conf`). `misc.allow_session_lock_restore` lets a new hyprlock take
over if one ever crashes.

### Boot to the lock screen (optional, no login manager)

Power on → the hyprlock screen → your password unlocks the desktop *and*
GNOME Keyring (so VS Code, Chromium etc. don't ask again). `install.sh` sets it
up when you answer yes (the default):

- `/etc/systemd/system/getty@tty1.service.d/autologin.conf`: tty1 logs in
  automatically. Other TTYs (Ctrl+Alt+F2...) still ask for a password.
- `~/.config/yonko/boot-to-lock`: tells `~/.zprofile` to replace the tty1
  shell with `hypr-session`, which waits for the GPU and starts Hyprland with
  `YONKO_LOCK_ON_START=1`, so `modules/autostart.lua` opens hyprlock before
  anything else. No shell is ever left on tty1: leaving Hyprland returns to the
  lock screen, and a failed start is retried (twice) and logged to
  `~/.local/state/yonko/hyprland-start.log`. Every tty1 login is logged to
  `~/.local/state/yonko/login.log`.
- `/etc/pam.d/hyprlock`: `auth optional pam_gnome_keyring.so` (optional: it
  can never stop you from unlocking).
- The display manager (GDM, SDDM...) is disabled, not removed.

Needs zsh as the login shell (install.sh sets it). `./uninstall.sh` undoes all
of it; by hand: remove `autologin.conf` and the flag file, then
`sudo systemctl enable gdm` (or your display manager).

## Themes

Two themes, switched as a whole:

| Theme | Look |
| --- | --- |
| **light** | monotone ink on grey paper (inspired by "hyprink monotone"): `#d9d9d9` desktop, `#cccccc` windows, `#3b3b3b` text |
| **dark** | Nord "Polar Night" blue-greys, soft contrast: `#3b4252` desktop, `#2e3440` windows, `#c5ccd8` text, Nord "Aurora" accents |

```sh
hypr-theme toggle      # or SUPER + SHIFT + T
hypr-theme dark        # / light
hypr-theme             # current theme
hypr-theme apply       # re-generate after editing a palette or template
```

All text and terminal colors are checked for contrast (4.5:1 or better), except
deliberately faint placeholders and shell hints.

**One palette per theme is the single source of truth**
(`hypr/.config/hypr/themes/`):

| File | What |
| --- | --- |
| `<name>.colors` | the palette: UI colors, status colors, 16 terminal colors, GTK color scheme |
| `<name>.lua` | look: gaps, rounding, blur, dim |
| `templates/*` | per-app color files with `{{key}}` slots |
| `light.kitty-extra` | light-only 256-color fixes for kitty |

Hyprland reads the palette directly. For everything else `hypr-theme` renders
the templates into the apps' config folders (outside the repo), which their
configs include:

| App | Generated file | Included by |
| --- | --- | --- |
| kitty | `~/.config/kitty/theme.conf` | `kitty.conf` |
| Waybar | `~/.config/waybar/theme.css` | `style.css` |
| rofi | `~/.config/rofi/theme.rasi` | `layout.rasi` |
| hyprlock | `~/.config/hypr/hyprlock-theme.conf` | `hyprlock.conf` |
| mako | `~/.config/mako/theme` | `config` (last line) |
| btop | `~/.config/btop/themes/current.theme` | `btop.conf` (`color_theme = "current"`) |
| GTK 4 | `~/.config/gtk-4.0/gtk.css` | GTK (both themes, chosen by color scheme) |

Switching saves the choice in `~/.local/state/yonko/theme`, sets the
GTK color scheme (GTK apps, browsers and Electron apps that follow the system
switch too; the GNOME session shares this setting), and reloads Hyprland,
Waybar, kitty and mako live. rofi and hyprlock pick it up next time they open;
open zsh prompts switch at their next prompt. Rendering is all-or-nothing: a
bad template changes nothing. GTK 3 apps use stock Adwaita (light or dark).

To add a theme: copy `light.colors` / `light.lua` to `<name>.*`, edit, then
`hypr-theme <name>`.

## Shell

Plain zsh, no framework (`zsh` package): `~/.zshrc` sets history, completion
(case-insensitive, menu), the `lsd` aliases, and loads zsh-autosuggestions and
zsh-syntax-highlighting from the distro packages. The prompt is
[Starship](https://starship.rs) (`~/.config/starship.toml`): folder, git branch
(gray, with a branch icon) and status, `❯` that turns into `✗` on errors. It
uses the terminal's colors, so it follows the theme through kitty.

Machine-specific lines go in `~/.zshrc.local` (and `~/.zprofile.local`), which
aren't part of the repo. `~/.zprofile` also holds the boot-to-lock-screen
start (see [Lock screen and idle](#lock-screen-and-idle)).

## Repository layout

Each top-level folder is a Stow package that mirrors `$HOME`:

| Package  | Links to                       | Contents |
| -------- | ------------------------------ | -------- |
| `hypr`   | `~/.config/hypr/`              | Hyprland (Lua), themes, hyprlock, hypridle |
| `bin`    | `~/.local/bin/`                | `hypr-*` helper scripts |
| `waybar` | `~/.config/waybar/`            | bar layout and style |
| `kitty`  | `~/.config/kitty/`             | terminal |
| `rofi`   | `~/.config/rofi/`              | launcher layout, power modal |
| `mako`   | `~/.config/mako/`              | notifications |
| `btop`   | `~/.config/btop/`              | system monitor |
| `zsh`    | `~/.zshrc`, `~/.zprofile`, `~/.config/starship.toml` | shell, prompt, boot to lock screen |
| `wallpapers` | `~/.local/share/yonko/wallpapers/` | bundled wallpapers |

### Scripts (`bin/.local/bin/`)

| Script | Does |
| --- | --- |
| `hypr-reload` | verify + reload Hyprland, Waybar, kitty, mako, hypridle (`-q` quiet, `-n` notify) |
| `hypr-theme` | switch / re-generate themes |
| `hypr-power` | power modal (`menu`), or `lock` / `logout` / `reboot` / `shutdown` (`--yes` skips confirming) |
| `hypr-screenshot` | screenshots (area, screen, window, all, menu) and `text` (OCR) |
| `hypr-clipboard` | clipboard history menu |
| `hypr-calc` | calculator menu |
| `hypr-windows` | window switcher |
| `hypr-wifi` | Wi-Fi menu |
| `hypr-internet` | internet status for Waybar |
| `hypr-notify` | notification controls (do-not-disturb, dismiss, restore) |
| `hypr-dropdown` | drop-down terminal toggle |
| `hypr-keys` | keybinding cheat sheet (`--print` for the terminal) |

### Hyprland config

`hyprland.lua` is only an entry point that loads each module:

| Module | Contents |
| --- | --- |
| `programs.lua` | terminal, file manager, launcher, main modifier |
| `monitors.lua` | generic monitor fallback |
| `env.lua` | environment variables |
| `autostart.lua` | Waybar, hypridle, clipboard recorder, GTK color scheme |
| `looks.lua` | gaps, borders, decoration, blur, animations (from the theme) |
| `layouts.lua` | dwindle / master / scrolling |
| `workspaces.lua` | 3 workspaces per monitor, left to right |
| `misc.lua` | background, layers, permissions |
| `input.lua` | keyboard, mouse, touchpad, gestures |
| `keybinds.lua` | key and mouse bindings, each with a description ("Category: what it does") that the cheat sheet shows |
| `rules.lua` | window and layer rules (floating tools, launcher blur) |
| `theme.lua` | active theme: palette + look |
| `host.lua` | loads `hosts/<hostname>.lua` (last) |

Check the config without applying it:

```sh
Hyprland --verify-config -c ~/.config/hypr/hyprland.lua
```

### Per-machine settings

`hosts/<hostname>.lua` is loaded after every other module, so it can override
anything (monitors, input, gaps...). Machines without one use the generic
config. To add a machine, create `hypr/.config/hypr/hosts/$(hostname).lua`, e.g.:

```lua
hl.monitor({ output = "eDP-1", mode = "preferred", position = "0x0", scale = "1.25" })
```

| Host       | Notes |
| ---------- | ----- |
| `sabbirpc` | desktop, two 1080p monitors (Mi left, Redmi right) |

## Status

Done:

- [x] Hyprland config in Lua modules, per-machine overrides
- [x] Install / uninstall scripts (GNU Stow, change log, distro menu)
- [x] Waybar, rofi launcher + menus, kitty, mako, hyprlock / hypridle
- [x] Screenshots, clipboard history, color picker
- [x] GTK apps
- [x] Light and dark themes, `hypr-theme` switcher
- [x] zsh + Starship, wallpaper picker with fade, bluetui
- [x] One-command install on Ubuntu, Fedora and Arch (tested in containers)
- [x] Boot straight to the lock screen; keyring unlocked by it

