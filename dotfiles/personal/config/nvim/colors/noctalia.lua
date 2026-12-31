-- Noctalia regenerates lua/matugen.lua when the wallpaper changes.
-- Base16 applies its palette without naming it. LazyVim needs the name.
require("matugen").setup()
vim.g.colors_name = "noctalia"
