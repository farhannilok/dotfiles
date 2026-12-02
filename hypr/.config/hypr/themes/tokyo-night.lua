-- Tokyo Night theme: shapes and effects, after Omarchy's looknfeel.conf
-- (square corners, 5/10 gaps, 2px border). Colors live in tokyo-night.colors.

return {
    look = {
        gaps_in     = 5,  -- between windows (the visible gap is 2x this)
        gaps_out    = 10, -- between windows and screen edges
        border_size = 2,
        rounding    = 0,

        -- Darken behind layers with dim_around (0 = off, 1 = black).
        dim_around = 0.3,

        -- Launcher backdrop blur: radius and passes (more = softer, more GPU).
        blur_size   = 2,
        blur_passes = 2,

        -- Drop shadows: off to keep it light on the GPU.
        shadow = false,
    },
}
