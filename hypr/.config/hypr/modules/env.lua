-- See https://wiki.hypr.land/configuring/core/environment-variables/

hl.env("XCURSOR_SIZE", "24")
hl.env("HYPRCURSOR_SIZE", "24")

-- Put ~/.local/bin (the hypr-* scripts) on PATH for the whole session, so
-- keybinds, autostart and every app launched from Hyprland (terminals
-- included) can find them. Display managers usually start Hyprland without
-- reading ~/.profile, so it isn't there by default. Skip if already present
-- (this file runs again on every reload).
local home = os.getenv("HOME") or ""
local path = os.getenv("PATH") or "/usr/local/bin:/usr/bin:/bin"
local localbin = home .. "/.local/bin"
if not (":" .. path .. ":"):find(":" .. localbin .. ":", 1, true) then
    hl.env("PATH", localbin .. ":" .. path)
end
