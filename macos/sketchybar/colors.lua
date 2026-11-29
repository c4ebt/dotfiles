-- Palette sampled from the almond-blossom painting (blue sky, sage branches,
-- cream blossoms, tiny red buds).
-- Key names are kept from the previous palette so items don't need changes;
-- the comment on each line says what it maps to now.
-- Format: 0xAARRGGBB
local M = {
  jade_deep   = 0xff14252a, -- darkest slate-teal (background)
  jade_dark   = 0xff1c3338,
  jade        = 0xff26454c, -- pill surface, deep sky shadow
  jade_mid    = 0xff3a6570, -- borders
  jade_bright = 0xff7faab8, -- the painting's sky blue
  ochre       = 0xffb4c697, -- primary accent: pale sage-green of new leaves
  gold        = 0xffe4e3b6, -- secondary highlight: blossom yellow-cream
  rust        = 0xffc5553b, -- red buds
  maroon      = 0xff7d2f22,
  cream       = 0xfff0eedc, -- main text: blossom white
  sage        = 0xff9db6ba, -- muted text: hazy blue-grey
  bark        = 0xff2a3d3a, -- dark branch outline
  red         = 0xffd0482f,
  transparent = 0x00000000,
}

M.bar = { bg = 0x4d14252a, border = 0xff1c3338 }
M.pill = { bg = M.jade, border = M.jade_mid }
M.popup = { bg = 0xf214252a, border = M.jade_mid }

function M.with_alpha(color, alpha)
  if alpha > 1.0 or alpha < 0.0 then return color end
  return (color & 0x00ffffff) | (math.floor(alpha * 255.0) << 24)
end

-- Hover tint for popup rows / buttons.
M.hover = M.with_alpha(M.jade_mid, 0.7)

return M
