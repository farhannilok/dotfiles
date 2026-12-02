-- See https://wiki.hypr.land/configuring/core/autostart/
-- Runs once when Hyprland starts (not on reload).

local theme = require("modules.theme")

hl.on("hyprland.start", function ()
    -- Boot to the lock screen: on autologin boots ~/.zprofile sets
    -- YONKO_LOCK_ON_START=1, so lock before anything else and ask for the
    -- password here. Logins through a display manager don't set it.
    if os.getenv("YONKO_LOCK_ON_START") == "1" then
        hl.exec_cmd("pidof hyprlock || hyprlock")
    end

    -- GTK/libadwaita apps follow the system color scheme; match the theme.
    -- (Shared with the GNOME session, which uses the same setting.)
    hl.exec_cmd("gsettings set org.gnome.desktop.interface color-scheme " .. theme.color_scheme)

    -- hypr-waybar starts Waybar with the active theme's bar layout.
    hl.exec_cmd((os.getenv("HOME") or "") .. "/.local/bin/hypr-waybar")

    -- Calendar popup, started hidden so the first click on the clock is instant.
    hl.exec_cmd((os.getenv("HOME") or "") .. "/.local/bin/hypr-calendar --warm")

    -- Wallpaper: hyprpaper with the image last picked (SUPER+W); see
    -- hypr-wallpaper. Falls back to awww if hyprpaper isn't installed.
    hl.exec_cmd((os.getenv("HOME") or "") .. "/.local/bin/hypr-wallpaper restore")

    -- Polkit agent: the password prompt for actions that need admin rights
    -- (mounting drives, Nautilus "Open as administrator"...).
    hl.exec_cmd("systemctl --user start hyprpolkitagent 2>/dev/null || "
        .. "{ p=$(ls /usr/lib*/hyprpolkitagent/hyprpolkitagent /usr/libexec/hyprpolkitagent 2>/dev/null | head -n1); "
        .. "[ -n \"$p\" ] && exec \"$p\"; }")

    -- Idle: dim, lock, screens off (hypridle.conf). Guard against a second
    -- copy in case its systemd unit is ever started too.
    hl.exec_cmd("pgrep -x hypridle >/dev/null || hypridle")

    -- Record clipboard history for SUPER+SHIFT+V (needs wl-clipboard + cliphist).
    hl.exec_cmd("command -v cliphist >/dev/null && wl-paste --type text  --watch cliphist store")
    hl.exec_cmd("command -v cliphist >/dev/null && wl-paste --type image --watch cliphist store")
end)
