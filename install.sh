#!/usr/bin/env bash
# Install packages and symlink these dotfiles into $HOME with GNU Stow.
#
# Usage: ./install.sh [options] [package ...]
#
#   --dry-run         Show what would happen, change nothing.
#   --distro NAME     ubuntu | arch | fedora | none. Skips the distro menu.
#   --no-packages     Same as --distro none: only link dotfiles.
#   --yes             Answer every question with its default.
#   --no-boot-lock    Don't set up booting straight to the lock screen.
#   --no-chromium     Don't install Chromium.
#   --no-shell        Don't make zsh the login shell.
#   package ...       Stow only these packages (default: every top-level folder).
#
# Installs only what the desktop uses (no recommended/weak extras), downloads
# what a distro doesn't package (JetBrainsMono Nerd Font, starship, bluetui,
# pulsemixer), links the dotfiles, renders the theme, and offers: boot to the
# lock screen, Chromium, zsh as login shell.
#
# Safe to re-run. Existing files that would block a link are moved to
# <file>.bak.<timestamp>, never deleted. Every change is recorded in
# ~/.local/state/yonko/changes.log so ./uninstall.sh can undo it.

set -euo pipefail

REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
TS="$(date +%Y%m%d-%H%M%S)"
STATE_DIR="${XDG_STATE_HOME:-$HOME/.local/state}/yonko"
STATE_LOG="$STATE_DIR/changes.log"
CFG="${XDG_CONFIG_HOME:-$HOME/.config}"
BIN="$HOME/.local/bin"

# Distro menu: id, label. A distro is supported once it has
# packages.<id>.txt and an install_packages_<id> function below.
DISTRO_IDS=(ubuntu arch fedora)
DISTRO_LABELS=("Ubuntu" "Arch Linux" "Fedora")

# Pinned downloads for things a distro doesn't package.
NERD_FONTS_VERSION="v3.5.1"
STARSHIP_VERSION="v1.27.0"
BLUETUI_VERSION="v0.8.3"
PULSEMIXER_VERSION="1.5.1"

# Repositories added for Hyprland / Chromium.
UBUNTU_HYPR_PPA="ppa:cppiber/hyprland"
UBUNTU_CHROMIUM_PPA="ppa:xtradeb/apps"
FEDORA_HYPR_COPR="sdegler/hyprland"

DRY_RUN=0
ASSUME_YES=0
DISTRO=""
STOW_PACKAGES=()
WANT_BOOT_LOCK=""   # "", yes, no
WANT_CHROMIUM=""
WANT_SHELL=""

log()  { printf '\033[1;34m::\033[0m %s\n' "$*"; }
warn() { printf '\033[1;33m!!\033[0m %s\n' "$*" >&2; }
die()  { printf '\033[1;31mxx\033[0m %s\n' "$*" >&2; exit 1; }

# Run a command, or just print it in dry-run mode.
run() {
    if (( DRY_RUN )); then
        printf '   [dry-run] %s\n' "$*"
    else
        "$@"
    fi
}

# Record a change for uninstall.sh: one tab-separated line per change.
#   ppa       <ppa>               apt repository added
#   copr      <repo>              Fedora COPR enabled
#   apt|dnf|pacman <package>      package installed
#   backup    <target> <backup>   existing file moved aside
#   mkdir     <dir>               directory created
#   link      <stow-package>      package symlinked
#   file      <path>              file/folder created in $HOME (downloads, flags)
#   sysfile   <path>              system file created (needs sudo to remove)
#   sysbackup <target> <backup>   system file changed; original kept as backup
#   dm        <unit>              display manager disabled
#   service   <unit>              system service enabled
#   shell     <old shell>         login shell changed
record() {
    (( DRY_RUN )) && return 0
    mkdir -p "$STATE_DIR"
    local IFS=$'\t'
    printf '%s\n' "$*" >> "$STATE_LOG"
}

usage() { sed -n '2,22p' "${BASH_SOURCE[0]}" | sed 's/^# \{0,1\}//'; }

while (( $# )); do
    case "$1" in
        --dry-run)      DRY_RUN=1 ;;
        --distro)       [[ $# -ge 2 ]] || die "--distro needs a value"; DISTRO="$2"; shift ;;
        --distro=*)     DISTRO="${1#*=}" ;;
        --no-packages)  DISTRO="none" ;;
        --yes|-y)       ASSUME_YES=1 ;;
        --no-boot-lock) WANT_BOOT_LOCK=no ;;
        --no-chromium)  WANT_CHROMIUM=no ;;
        --no-shell)     WANT_SHELL=no ;;
        -h|--help)      usage; exit 0 ;;
        -*)             die "Unknown option: $1 (see --help)" ;;
        *)              STOW_PACKAGES+=("${1%/}") ;;
    esac
    shift
done

(( EUID != 0 )) || die "Run as your normal user, not root. sudo is used where needed."

# ask "Question" Y|N -> 0 for yes. Uses the default without a terminal or
# with --yes.
ask() {
    local q="$1" def="$2" hint reply
    [[ "$def" == Y ]] && hint="[Y/n]" || hint="[y/N]"
    if (( ASSUME_YES )) || [[ ! -t 0 ]]; then
        log "$q $hint -> ${def}"
        [[ "$def" == Y ]]; return
    fi
    read -r -p "$(printf '\033[1;34m??\033[0m %s %s ' "$q" "$hint")" reply
    reply="${reply:-$def}"
    [[ "$reply" =~ ^[Yy] ]]
}

# ---------------------------------------------------------------------------
# Distro selection
# ---------------------------------------------------------------------------

is_supported() { declare -F "install_packages_$1" >/dev/null && [[ -f "$REPO/packages.$1.txt" ]]; }

# Best guess from /etc/os-release; empty if unknown.
detect_distro() {
    local id="" like=""
    if [[ -r /etc/os-release ]]; then
        id="$(. /etc/os-release; echo "${ID:-}")"
        like="$(. /etc/os-release; echo "${ID_LIKE:-}")"
    fi
    case " $id $like " in
        *" ubuntu "*) echo ubuntu ;;
        *" arch "*)   echo arch ;;
        *" fedora "*) echo fedora ;;
    esac
}

choose_distro() {
    local detected i choice default=$(( ${#DISTRO_IDS[@]} + 1 ))
    detected="$(detect_distro)"

    if [[ -n "$DISTRO" ]]; then
        [[ "$DISTRO" == none || " ${DISTRO_IDS[*]} " == *" $DISTRO "* ]] \
            || die "Unknown distro: $DISTRO (choose: ${DISTRO_IDS[*]} none)"
    elif [[ ! -t 0 || $ASSUME_YES == 1 ]]; then
        # No terminal to ask: use the detected distro, else skip packages.
        DISTRO="${detected:-none}"
        log "Using distro: $DISTRO"
    else
        echo
        echo "Which distro is this? (installs packages for it)"
        for i in "${!DISTRO_IDS[@]}"; do
            local id="${DISTRO_IDS[$i]}" note=""
            is_supported "$id" || note="  (not supported yet)"
            [[ "$id" == "$detected" ]] && { note="$note  <- detected"; default=$((i + 1)); }
            printf '  %d) %s%s\n' $((i + 1)) "${DISTRO_LABELS[$i]}" "$note"
        done
        printf '  %d) None: skip packages, only link dotfiles\n' $(( ${#DISTRO_IDS[@]} + 1 ))
        while :; do
            read -r -p "Choose [${default}]: " choice
            choice="${choice:-$default}"
            if [[ "$choice" =~ ^[0-9]+$ ]] && (( choice >= 1 && choice <= ${#DISTRO_IDS[@]} + 1 )); then
                break
            fi
            echo "Enter a number from 1 to $(( ${#DISTRO_IDS[@]} + 1 ))."
        done
        if (( choice <= ${#DISTRO_IDS[@]} )); then
            DISTRO="${DISTRO_IDS[$((choice - 1))]}"
        else
            DISTRO="none"
        fi
        echo
    fi

    if [[ "$DISTRO" != none && -n "$detected" && "$DISTRO" != "$detected" ]]; then
        warn "You chose $DISTRO, but this looks like $detected."
    fi
}

# Ask the questions up front, so the rest runs without stopping.
ask_questions() {
    if [[ -z "$WANT_BOOT_LOCK" ]]; then
        ask "Boot straight to the Hyprland lock screen (auto-login on tty1, password on the lock screen)?" Y \
            && WANT_BOOT_LOCK=yes || WANT_BOOT_LOCK=no
    fi
    if [[ -z "$WANT_CHROMIUM" ]]; then
        if [[ "$DISTRO" == none ]] || command -v chromium >/dev/null || command -v chromium-browser >/dev/null; then
            WANT_CHROMIUM=no
        else
            ask "Install Chromium (browser on SUPER+SHIFT+B)?" Y && WANT_CHROMIUM=yes || WANT_CHROMIUM=no
        fi
    fi
    if [[ -z "$WANT_SHELL" ]]; then
        if [[ "$(basename "${SHELL:-}")" == zsh ]]; then
            WANT_SHELL=no
        elif [[ "$WANT_BOOT_LOCK" == yes ]]; then
            WANT_SHELL=yes   # booting to the lock screen runs from zsh's login file
            log "zsh becomes your login shell (needed to boot to the lock screen)."
        else
            ask "Make zsh your login shell?" Y && WANT_SHELL=yes || WANT_SHELL=no
        fi
    fi
}

# ---------------------------------------------------------------------------
# Packages
# ---------------------------------------------------------------------------

# Read packages.<distro>.txt into the array named by $2.
read_package_list() {
    local -n _out="$2"
    local pkg
    while IFS= read -r pkg; do
        pkg="${pkg%%#*}"; pkg="${pkg//[[:space:]]/}"
        [[ -n "$pkg" ]] && _out+=("$pkg")
    done < "$REPO/packages.$1.txt"
}

# installed <manager> <package>
installed() {
    case "$1" in
        apt)    dpkg-query -W -f='${Status}' "$2" 2>/dev/null | grep -q "install ok installed" ;;
        dnf)    rpm -q --whatprovides "$2" >/dev/null 2>&1 ;;
        pacman) pacman -Qq "$2" >/dev/null 2>&1 ;;
    esac
}

# missing_from <manager> <package...>: print the ones not installed.
missing_from() {
    local mgr="$1" pkg; shift
    for pkg in "$@"; do
        installed "$mgr" "$pkg" || printf '%s\n' "$pkg"
    done
}

install_packages_ubuntu() {
    command -v apt-get >/dev/null || die "apt-get not found. Is this really Ubuntu? Re-run with --distro none to skip packages."

    local wanted=() missing=() pkg
    read_package_list ubuntu wanted
    mapfile -t missing < <(missing_from apt "${wanted[@]}")
    if (( ${#missing[@]} == 0 )); then
        log "All ${#wanted[@]} packages already installed."
        return
    fi
    log "Missing packages: ${missing[*]}"

    # Hyprland on Ubuntu comes from a PPA.
    add_ppa "$UBUNTU_HYPR_PPA"
    run sudo apt-get update
    run sudo apt-get install -y --no-install-recommends "${missing[@]}"
    for pkg in "${missing[@]}"; do
        record apt "$pkg"
    done
}

# add_ppa ppa:owner/name (once; recorded).
add_ppa() {
    local ppa="$1" match="${1#ppa:}"
    grep -rqs "${match%/*}/${match#*/}" /etc/apt/sources.list /etc/apt/sources.list.d/ && return 0
    log "Adding $ppa"
    if ! command -v add-apt-repository >/dev/null; then
        run sudo apt-get install -y --no-install-recommends software-properties-common
        record apt software-properties-common
    fi
    run sudo add-apt-repository -y "$ppa"
    record ppa "$ppa"
}

install_packages_fedora() {
    command -v dnf >/dev/null || die "dnf not found. Is this really Fedora? Re-run with --distro none to skip packages."

    local wanted=() missing=() pkg
    read_package_list fedora wanted
    mapfile -t missing < <(missing_from dnf "${wanted[@]}")
    if (( ${#missing[@]} == 0 )); then
        log "All ${#wanted[@]} packages already installed."
        return
    fi
    log "Missing packages: ${missing[*]}"

    # Hyprland on Fedora comes from a COPR.
    if ! grep -qsr "${FEDORA_HYPR_COPR/\//:}" /etc/yum.repos.d/; then
        log "Enabling COPR $FEDORA_HYPR_COPR"
        installed dnf dnf-plugins-core || installed dnf dnf5-plugins \
            || run sudo dnf install -y dnf-plugins-core
        run sudo dnf copr enable -y "$FEDORA_HYPR_COPR"
        record copr "$FEDORA_HYPR_COPR"
    fi
    run sudo dnf install -y --setopt=install_weak_deps=False "${missing[@]}"
    for pkg in "${missing[@]}"; do
        record dnf "$pkg"
    done
}

install_packages_arch() {
    command -v pacman >/dev/null || die "pacman not found. Is this really Arch? Re-run with --distro none to skip packages."

    local wanted=() missing=() pkg confirm=()
    read_package_list arch wanted
    mapfile -t missing < <(missing_from pacman "${wanted[@]}")
    if (( ${#missing[@]} == 0 )); then
        log "All ${#wanted[@]} packages already installed."
        return
    fi
    log "Missing packages: ${missing[*]}"
    [[ -t 0 && $ASSUME_YES == 0 ]] || confirm=(--noconfirm)
    # Arch doesn't support partial upgrades: sync and upgrade together.
    run sudo pacman -Syu --needed "${confirm[@]}" "${missing[@]}"
    for pkg in "${missing[@]}"; do
        record pacman "$pkg"
    done
}

install_packages() {
    [[ "$DISTRO" == none ]] && { log "Skipping packages."; return; }
    is_supported "$DISTRO" || die "No package list for $DISTRO."
    log "Installing packages for: $DISTRO"
    "install_packages_$DISTRO"
}

# ---------------------------------------------------------------------------
# Downloads: what a distro doesn't package (only if still missing)
# ---------------------------------------------------------------------------

# (Not `fc-list | grep -q`: with pipefail, grep quitting early fails the pipe.)
have_nerd_font() { [[ "$(fc-list : family 2>/dev/null)" == *"JetBrainsMono Nerd Font"* ]]; }

arch_triple() {
    case "$(uname -m)" in
        x86_64)        echo x86_64 ;;
        aarch64|arm64) echo aarch64 ;;
        *)             echo "" ;;
    esac
}

ensure_bin_dir() {
    [[ -d "$BIN" ]] && return 0
    run mkdir -p "$BIN"
    record mkdir "$BIN"
}

# fetch <url> <dest>: download to a temp file, then move into place.
fetch() {
    if (( DRY_RUN )); then
        printf '   [dry-run] download %s -> %s\n' "$1" "$2"
        return 0
    fi
    local tmp
    tmp="$(mktemp)"
    if ! curl -fsSL --retry 2 -o "$tmp" "$1"; then
        rm -f "$tmp"
        warn "Download failed: $1"
        return 1
    fi
    mv "$tmp" "$2"
}

install_font() {
    have_nerd_font && return 0
    local dir="$HOME/.local/share/fonts/JetBrainsMonoNerdFont"
    log "Installing JetBrainsMono Nerd Font $NERD_FONTS_VERSION"
    if (( DRY_RUN )); then
        printf '   [dry-run] download JetBrainsMono.tar.xz -> %s\n' "$dir"
        return 0
    fi
    local tar
    tar="$(mktemp)"
    fetch "https://github.com/ryanoasis/nerd-fonts/releases/download/$NERD_FONTS_VERSION/JetBrainsMono.tar.xz" "$tar" || return 0
    mkdir -p "$dir"
    tar -xJf "$tar" -C "$dir" --wildcards '*.ttf'
    rm -f "$tar"
    record file "$dir"
    fc-cache -f "$dir" >/dev/null 2>&1 || true
}

install_starship() {
    command -v starship >/dev/null && return 0
    local a; a="$(arch_triple)"
    [[ -n "$a" ]] || { warn "No starship download for $(uname -m); install it yourself."; return 0; }
    log "Installing starship $STARSHIP_VERSION to ~/.local/bin"
    ensure_bin_dir
    (( DRY_RUN )) && { printf '   [dry-run] download starship -> %s\n' "$BIN/starship"; return 0; }
    local tgz; tgz="$(mktemp)"
    fetch "https://github.com/starship/starship/releases/download/$STARSHIP_VERSION/starship-$a-unknown-linux-musl.tar.gz" "$tgz" || return 0
    tar -xzf "$tgz" -C "$BIN" starship && chmod +x "$BIN/starship"
    rm -f "$tgz"
    record file "$BIN/starship"
}

install_bluetui() {
    command -v bluetui >/dev/null && return 0
    local a; a="$(arch_triple)"
    [[ -n "$a" ]] || { warn "No bluetui download for $(uname -m); install it yourself."; return 0; }
    log "Installing bluetui $BLUETUI_VERSION to ~/.local/bin"
    ensure_bin_dir
    fetch "https://github.com/pythops/bluetui/releases/download/$BLUETUI_VERSION/bluetui-$a-linux-musl" "$BIN/bluetui" || return 0
    run chmod +x "$BIN/bluetui"
    record file "$BIN/bluetui"
}

install_pulsemixer() {
    command -v pulsemixer >/dev/null && return 0
    log "Installing pulsemixer $PULSEMIXER_VERSION to ~/.local/bin"
    ensure_bin_dir
    fetch "https://raw.githubusercontent.com/GeorgeFilipkin/pulsemixer/$PULSEMIXER_VERSION/pulsemixer" "$BIN/pulsemixer" || return 0
    run chmod +x "$BIN/pulsemixer"
    record file "$BIN/pulsemixer"
}

install_extras() {
    [[ "$DISTRO" == none ]] && return 0
    command -v curl >/dev/null || { warn "curl is missing: skipping downloads."; return 0; }
    install_font
    install_starship
    install_bluetui
    install_pulsemixer
}

# ---------------------------------------------------------------------------
# Chromium (optional)
# ---------------------------------------------------------------------------

install_chromium() {
    [[ "$WANT_CHROMIUM" == yes ]] || return 0
    log "Installing Chromium"
    case "$DISTRO" in
        arch)
            run sudo pacman -S --needed --noconfirm chromium && record pacman chromium ;;
        fedora)
            run sudo dnf install -y --setopt=install_weak_deps=False chromium && record dnf chromium ;;
        ubuntu)
            # Ubuntu's own "chromium" is a snap wrapper. xtradeb ships a real
            # .deb; the pin takes only Chromium from that PPA, nothing else.
            add_ppa "$UBUNTU_CHROMIUM_PPA"
            local pin=/etc/apt/preferences.d/yonko-chromium
            if [[ ! -f "$pin" ]]; then
                if (( DRY_RUN )); then
                    printf '   [dry-run] write %s\n' "$pin"
                else
                    sudo tee "$pin" >/dev/null <<'EOF'
# Written by yonko install.sh: Chromium (only) from ppa:xtradeb/apps.
Package: *
Pin: release o=LP-PPA-xtradeb-apps
Pin-Priority: 100

Package: chromium*
Pin: release o=LP-PPA-xtradeb-apps
Pin-Priority: 700
EOF
                fi
                record sysfile "$pin"
            fi
            run sudo apt-get update
            run sudo apt-get install -y --no-install-recommends chromium && record apt chromium ;;
    esac
}

# ---------------------------------------------------------------------------
# System setup: services, login shell, boot to the lock screen
# ---------------------------------------------------------------------------

have_systemd() { [[ -d /run/systemd/system ]]; }

enable_services() {
    [[ "$DISTRO" == none ]] && return 0
    have_systemd || return 0
    if systemctl list-unit-files bluetooth.service >/dev/null 2>&1 \
        && ! systemctl is-enabled -q bluetooth.service 2>/dev/null; then
        log "Enabling Bluetooth"
        run sudo systemctl enable --now bluetooth.service && record service bluetooth.service
    fi
    if systemctl list-unit-files NetworkManager.service >/dev/null 2>&1 \
        && ! systemctl is-active -q NetworkManager.service 2>/dev/null \
        && ! systemctl is-active -q systemd-networkd.service 2>/dev/null; then
        log "Enabling NetworkManager"
        run sudo systemctl enable --now NetworkManager.service && record service NetworkManager.service
    fi
}

set_login_shell() {
    [[ "$WANT_SHELL" == yes ]] || return 0
    local zsh; zsh="$(command -v zsh || true)"
    [[ -n "$zsh" ]] || { warn "zsh isn't installed: login shell unchanged."; return 0; }
    local old; old="$(getent passwd "$USER" | cut -d: -f7)"
    [[ "$old" == "$zsh" ]] && return 0
    log "Making zsh your login shell"
    run sudo usermod -s "$zsh" "$USER" && record shell "$old"
}

# sudo_write <path> <content>: create/replace a root-owned file.
sudo_write() {
    if (( DRY_RUN )); then
        printf '   [dry-run] write %s\n' "$1"
        return 0
    fi
    sudo mkdir -p "$(dirname "$1")"
    printf '%s' "$2" | sudo tee "$1" >/dev/null
}

setup_boot_lock() {
    [[ "$WANT_BOOT_LOCK" == yes ]] || return 0
    if ! have_systemd; then
        warn "No systemd: skipping boot-to-lock-screen."
        return 0
    fi
    local agetty; agetty="$(command -v agetty || echo /sbin/agetty)"
    log "Setting up: boot -> lock screen -> desktop"

    # 1. tty1 logs in automatically (other TTYs still ask for a password).
    local dropin=/etc/systemd/system/getty@tty1.service.d/autologin.conf
    local want
    want="[Service]
ExecStart=
ExecStart=-$agetty -o '-p -f -- \\\\u' --noclear --autologin $USER %I \$TERM
"
    if [[ "$(cat "$dropin" 2>/dev/null)" != "${want%$'\n'}" ]]; then
        [[ -f "$dropin" ]] || record sysfile "$dropin"
        sudo_write "$dropin" "$want"
    fi

    # 2. The flag ~/.zprofile checks before starting Hyprland on tty1.
    local flag="$CFG/yonko/boot-to-lock"
    if [[ ! -f "$flag" ]]; then
        run mkdir -p "$(dirname "$flag")"
        (( DRY_RUN )) || echo "Created by install.sh: tty1 starts Hyprland locked (see ~/.zprofile)." > "$flag"
        record file "$flag"
    fi

    # 3. The lock screen password also unlocks GNOME Keyring.
    local pam=/etc/pam.d/hyprlock
    if [[ ! -f "$pam" ]]; then
        sudo_write "$pam" $'# PAM configuration file for hyprlock (written by yonko install.sh)\nauth        include     login\nauth        optional    pam_gnome_keyring.so\n'
        record sysfile "$pam"
    elif ! grep -q pam_gnome_keyring "$pam"; then
        run sudo cp -p "$pam" "$pam.yonko-bak"
        record sysbackup "$pam" "$pam.yonko-bak"
        if (( DRY_RUN )); then
            printf '   [dry-run] append pam_gnome_keyring to %s\n' "$pam"
        else
            echo 'auth        optional    pam_gnome_keyring.so' | sudo tee -a "$pam" >/dev/null
        fi
    fi

    # 4. Faster console login (Ubuntu/Debian): the message of the day scripts
    #    wait for the network and delay the tty1 login by seconds. Turn them
    #    off for console logins (SSH keeps its own message of the day).
    local login=/etc/pam.d/login
    if [[ -f "$login" ]] && grep -qE '^session[[:space:]]+optional[[:space:]]+pam_motd\.so' "$login"; then
        log "Skipping the message of the day on console login (saves a few seconds)"
        run sudo cp -p "$login" "$login.yonko-bak"
        record sysbackup "$login" "$login.yonko-bak"
        run sudo sed -i -E 's/^(session[[:space:]]+optional[[:space:]]+pam_motd\.so.*)$/# \1   # disabled by yonko install.sh/' "$login"
    fi

    # 5. No graphical login screen: disable (not remove) the display manager.
    local dm_link=/etc/systemd/system/display-manager.service dm
    if [[ -L "$dm_link" ]]; then
        dm="$(basename "$(readlink "$dm_link")")"
        if [[ -e "$dm_link" ]]; then
            log "Disabling the login screen ($dm); re-enable with: sudo systemctl enable $dm"
            run sudo systemctl disable "$dm" && record dm "$dm"
        else
            log "Removing a broken display-manager link (to the uninstalled $dm)"
            run sudo rm "$dm_link"
        fi
    fi
    run sudo systemctl daemon-reload
}

# ---------------------------------------------------------------------------
# Desktop settings
# ---------------------------------------------------------------------------

set_fonts() {
    (( DRY_RUN )) && return 0
    command -v gsettings >/dev/null || return 0
    gsettings set org.gnome.desktop.interface monospace-font-name 'JetBrainsMono Nerd Font 11' 2>/dev/null || true
    gsettings set org.gnome.desktop.interface cursor-theme 'Adwaita' 2>/dev/null || true
    gsettings set org.gnome.desktop.interface cursor-size 24 2>/dev/null || true
    if ! have_nerd_font; then
        warn "JetBrainsMono Nerd Font isn't installed: icons in the bar and terminal will be missing."
    fi
}

# ---------------------------------------------------------------------------
# Dotfiles
# ---------------------------------------------------------------------------

PENDING=0

# Move aside any real file (or foreign symlink) where a package wants a link.
backup_conflicts() {
    local pkg="$1" src rel target
    while IFS= read -r -d '' src; do
        rel="${src#"$REPO/$pkg/"}"
        target="$HOME/$rel"

        # Nothing there, or already resolves to this repo file: fine.
        [[ -e "$target" || -L "$target" ]] || continue
        [[ "$(readlink -f "$target")" == "$(readlink -f "$src")" ]] && continue

        warn "Backing up $target -> $target.bak.$TS"
        run mv "$target" "$target.bak.$TS"
        record backup "$target" "$target.bak.$TS"
        PENDING=$((PENDING + 1))
    done < <(find "$REPO/$pkg" \( -type f -o -type l \) -print0)
}

# Create the first two directory levels (e.g. ~/.config and ~/.config/hypr) as
# real directories. Otherwise Stow may "fold" them into a single symlink, and
# on a fresh machine all of ~/.config would point into this repo.
# Deeper folders (e.g. hypr/modules) are still folded, so new files appear
# without re-running.
make_parent_dirs() {
    local pkg="$1" dir
    while IFS= read -r -d '' dir; do
        dir="$HOME/${dir#"$REPO/$pkg/"}"
        [[ -d "$dir" ]] && continue
        run mkdir -p "$dir"
        record mkdir "$dir"
        PENDING=$((PENDING + 1))
    done < <(find "$REPO/$pkg" -mindepth 1 -maxdepth 2 -type d -print0)
}

# Remove dangling symlinks that point into this repo (files deleted or moved
# in the repo since the last install), so they don't linger in $HOME.
prune_stale_links() {
    local repo_real link target
    repo_real="$(cd "$REPO" && pwd -P)"
    while IFS= read -r -d '' link; do
        target="$(readlink -m "$link")"
        [[ "$target" == "$repo_real/"* ]] || continue
        log "Removing stale link ${link/#$HOME/\~}"
        run rm "$link"
    done < <(find "$HOME/.config" -maxdepth 3 -xtype l -print0 2>/dev/null
             find "$HOME/.local/bin" -maxdepth 1 -xtype l -print0 2>/dev/null
             find "$HOME/.oh-my-zsh/custom" -maxdepth 2 -xtype l -print0 2>/dev/null)
}

# Render the active theme's colors for kitty, Waybar, rofi, hyprlock, mako and
# GTK (files the linked configs include). Uses the repo copy of the themes, so
# it works on the first install too.
generate_theme() {
    local theme="$REPO/bin/.local/bin/hypr-theme"
    [[ -x "$theme" && -d "$REPO/hypr/.config/hypr/themes" ]] || return 0
    # GTK reads its colors from ~/.config/gtk-4.0/gtk.css; no package creates
    # that folder, so make it (recorded, so uninstall removes it again).
    local gtk_dir="$HOME/.config/gtk-4.0"
    if [[ ! -d "$gtk_dir" ]]; then
        run mkdir -p "$gtk_dir"
        record mkdir "$gtk_dir"
    fi
    if (( DRY_RUN )); then
        printf '   [dry-run] hypr-theme apply --no-reload (generate theme colors)\n'
        return 0
    fi
    HYPR_THEMES_DIR="$REPO/hypr/.config/hypr/themes" "$theme" apply --no-reload \
        && log "Theme: $("$theme")" || warn "Generating theme colors failed (run: hypr-theme apply)"
}


link_dotfiles() {
    local have_stow=1
    command -v stow >/dev/null || have_stow=0
    (( have_stow || DRY_RUN )) \
        || die "stow is not installed. Install it with your package manager, then re-run."

    if (( ${#STOW_PACKAGES[@]} == 0 )); then
        local d
        for d in "$REPO"/*/; do
            STOW_PACKAGES+=("$(basename "$d")")
        done
    fi

    prune_stale_links

    local pkg
    for pkg in "${STOW_PACKAGES[@]}"; do
        [[ -d "$REPO/$pkg" ]] || die "No such package: $pkg"
        backup_conflicts "$pkg"
        make_parent_dirs "$pkg"
    done

    log "Linking: ${STOW_PACKAGES[*]}"
    if (( DRY_RUN && (PENDING || !have_stow) )); then
        printf '   [dry-run] stow --restow --dir %s --target %s %s\n' "$REPO" "$HOME" "${STOW_PACKAGES[*]}"
        if (( have_stow )); then
            printf '   [dry-run] (link preview skipped: it needs the backups/folders above to exist first)\n'
        else
            printf '   [dry-run] (link preview skipped: stow is not installed yet)\n'
        fi
    elif (( DRY_RUN )); then
        stow --no --verbose --restow --dir "$REPO" --target "$HOME" "${STOW_PACKAGES[@]}" 2>&1 \
            | sed 's/^/   [dry-run] /' || true
    else
        stow --restow --dir "$REPO" --target "$HOME" "${STOW_PACKAGES[@]}"
        for pkg in "${STOW_PACKAGES[@]}"; do
            record link "$pkg"
        done
    fi
}

# ---------------------------------------------------------------------------
# Reload
# ---------------------------------------------------------------------------

reload_hyprland() {
    # Same script as the SUPER+SHIFT+R keybind; run from the repo so it works
    # even before bin/ is linked. Only inside a running Hyprland.
    local reload="$REPO/bin/.local/bin/hypr-reload"
    [[ -x "$reload" && -n "${HYPRLAND_INSTANCE_SIGNATURE:-}" ]] || return 0
    log "Reloading configs:"
    "$reload" --quiet && log "All configs reloaded." \
        || warn "Reload reported errors (see above). Fix them, then run: hypr-reload"
}

next_steps() {
    echo
    log "Done."
    [[ -f "$HOME/.zshrc.bak.$TS" ]] \
        && log "Your old ~/.zshrc is at ~/.zshrc.bak.$TS; put machine-specific lines in ~/.zshrc.local."
    if [[ "$WANT_BOOT_LOCK" == yes ]] && (( ! DRY_RUN )); then
        log "Reboot: the lock screen comes up by itself; your password unlocks the desktop and the keyring."
    elif [[ -z "${HYPRLAND_INSTANCE_SIGNATURE:-}" ]]; then
        log "Start Hyprland from your login screen (or run: start-hyprland)."
    fi
}

(( DRY_RUN )) && log "Dry run: nothing will be changed."
choose_distro
ask_questions
install_packages
install_extras
install_chromium
link_dotfiles
generate_theme
set_fonts
enable_services
set_login_shell
setup_boot_lock
(( DRY_RUN )) || reload_hyprland
next_steps
