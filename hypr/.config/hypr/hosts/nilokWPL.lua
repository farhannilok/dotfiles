-- nilokWPL: desktop with two 1080p monitors.

-- HDMI-A-3 left, HDMI-A-1 right. Both report HDR but are 8-bit panels:
-- keep them in plain sRGB (no HDR / wide gamut switching for fullscreen video).
hl.monitor({ output = "HDMI-A-3", mode = "1920x1080@60", position = "0x0",    scale = "1",
             supports_hdr = false, supports_wide_color = false })
hl.monitor({ output = "HDMI-A-1", mode = "1920x1080@60", position = "1920x0", scale = "1",
             supports_hdr = false, supports_wide_color = false })
-- Workspaces are assigned automatically, 3 per monitor left to right
-- (modules/workspaces.lua): left 1-3, right 4-6.
