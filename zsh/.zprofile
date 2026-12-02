# zsh login shell (yonko).
#
# Boot to the lock screen: when ./install.sh set this up (flag file below),
# tty1 is logged in automatically (getty override in
# /etc/systemd/system/getty@tty1.service.d/autologin.conf) and starts Hyprland
# here (through hypr-session). YONKO_LOCK_ON_START makes Hyprland open hyprlock before anything else
# (modules/autostart.lua), so the password is asked on the lock screen; it
# also unlocks GNOME Keyring (pam_gnome_keyring in /etc/pam.d/hyprlock).
# Other TTYs (Ctrl+Alt+F2...) still ask for a password as usual.
# Machine-specific login lines go in ~/.zprofile.local.

[[ -r "$HOME/.zprofile.local" ]] && source "$HOME/.zprofile.local"

# On tty1 (the console autologin lands on), decide whether to start Hyprland.
# Each decision is logged to ~/.local/state/yonko/login.log, and a reason is
# printed if it doesn't start, so a failure is never silent.
_yonko_flag="${XDG_CONFIG_HOME:-$HOME/.config}/yonko/boot-to-lock"
_yonko_tty="${TTY:-$(tty 2>/dev/null)}"
if [[ "$_yonko_tty" == /dev/tty1 || "${XDG_VTNR:-}" == 1 ]] && [[ -z "$WAYLAND_DISPLAY$DISPLAY" ]]; then
    _yonko_why=""
    [[ -f "$_yonko_flag" ]] || _yonko_why="no $_yonko_flag (boot-to-lock not set up)"
    { command -v start-hyprland || command -v Hyprland; } >/dev/null || _yonko_why="Hyprland is not installed"
    mkdir -p "${XDG_STATE_HOME:-$HOME/.local/state}/yonko"
    print -r -- "$(date '+%F %T') tty=$_yonko_tty vtnr=${XDG_VTNR:-} start=${_yonko_why:-yes}" \
        >> "${XDG_STATE_HOME:-$HOME/.local/state}/yonko/login.log"
    [[ -n "$_yonko_why" ]] && print -r -- "yonko: not starting Hyprland: $_yonko_why"
fi
if [[ -z "${_yonko_why-unset}" ]]; then
    # Replace this shell with the session script: no interactive shell is
    # ever left on tty1, and Hyprland runs without zsh's job control (which
    # could suspend it on the console). See bin/.local/bin/hypr-session.
    if [[ -x "$HOME/.local/bin/hypr-session" ]]; then
        exec "$HOME/.local/bin/hypr-session"
    fi
    export YONKO_LOCK_ON_START=1
    if command -v start-hyprland >/dev/null; then exec start-hyprland; else exec Hyprland; fi
fi
unset _yonko_flag _yonko_tty _yonko_why
