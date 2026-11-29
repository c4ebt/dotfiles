-- Nerd Font (Material Design) glyphs, by codepoint so the source stays readable.
local c = utf8.char

return {
  apple = c(0xf0035),
  chevron = c(0xf0142),
  calendar = c(0xf00ed),
  clock = c(0xf0150),
  cpu = c(0xf0ee0),
  memory = c(0xf035b),
  battery = {
    _100 = c(0xf0079), _70 = c(0xf0080), _50 = c(0xf007e),
    _20 = c(0xf007b), _0 = c(0xf008e), charging = c(0xf0084),
  },
  volume = {
    high = c(0xf057e), medium = c(0xf0580), low = c(0xf057f), off = c(0xf0581),
  },
  wifi = {
    on = c(0xf05a9), off = c(0xf05aa),
  },
  bluetooth = {
    on = c(0xf00af), off = c(0xf00b2), connected = c(0xf00b1),
  },
  media = {
    music = c(0xf075a), play = c(0xf040a), pause = c(0xf03e4),
    next = c(0xf04ad), prev = c(0xf04ae),
  },
  slack = c(0xf04b1),
}
