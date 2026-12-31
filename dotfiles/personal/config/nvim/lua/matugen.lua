 local M = {}

function M.setup()
  require('base16-colorscheme').setup({
    base00 = '#0d1830',
    base01 = '#112040',
    base02 = '#162850',
    base03 = '#5f656f',
    base04 = '#afb1b6',
    base05 = '#f2f2f3',
    base06 = '#f2f2f3',
    base07 = '#f2f2f3',
    base08 = '#fd4663',
    base09 = '#af5ed4',
    base0A = '#6f5cd6',
    base0B = '#678fe4',
    base0C = '#cf96e9',
    base0D = '#93afec',
    base0E = '#a396e9',
    base0F = '#c6bef4',
  })

  local hi = function(group, opts)
    vim.api.nvim_set_hl(0, group, opts)
  end

  -- telescope.nvim
  hi('TelescopeNormal',         { fg = '#f2f2f3',          bg = '#0d1830' })
  hi('TelescopeBorder',         { fg = '#5f656f',             bg = '#0d1830' })
  hi('TelescopePromptNormal',   { fg = '#f2f2f3',          bg = '#0d1830' })
  hi('TelescopePromptBorder',   { fg = '#5f656f',             bg = '#0d1830' })
  hi('TelescopePromptPrefix',   { fg = '#678fe4',             bg = '#0d1830' })
  hi('TelescopePromptCounter',  { fg = '#afb1b6',  bg = '#0d1830' })
  hi('TelescopePromptTitle',    { fg = '#0d1830',             bg = '#678fe4' })
  hi('TelescopePreviewTitle',   { fg = '#0d1830',             bg = '#6f5cd6' })
  hi('TelescopeResultsTitle',   { fg = '#0d1830',             bg = '#af5ed4' })
  hi('TelescopeSelection',      { fg = '#f2f2f3',          bg = '#162850' })
  hi('TelescopeSelectionCaret', { fg = '#678fe4',             bg = '#162850' })
  hi('TelescopeMatching',       { fg = '#678fe4',             bold = true })

  -- mini.pick
  hi('MiniPickNormal',         { fg = '#f2f2f3',          bg = '#0d1830' })
  hi('MiniPickBorder',         { fg = '#5f656f',             bg = '#0d1830' })
  hi('MiniPickPrompt',   { fg = '#f2f2f3',          bg = '#0d1830' })
  hi('MiniPickPromptPrefix',   { fg = '#678fe4',             bg = '#0d1830' })
  hi('MiniPickBorderText',    { fg = '#0d1830',             bg = '#678fe4' })
  hi('MiniPickMatchCurrent',      { fg = '#f2f2f3',          bg = '#162850' })
  hi('MiniPickPromptCaret', { fg = '#678fe4',             bg = '#162850' })
  hi('MiniPickMatchRanges',       { fg = '#678fe4',             bold = true })
end

-- Register a signal handler for SIGUSR1 (matugen updates).
-- The handler re-requires this module, which re-runs the code below, so the
-- previous handle is stopped first; otherwise handlers double on every signal.
if _G.__matugen_signal then
  _G.__matugen_signal:stop()
  _G.__matugen_signal:close()
end

local signal = vim.uv.new_signal()
_G.__matugen_signal = signal
signal:start(
  'sigusr1',
  vim.schedule_wrap(function()
    package.loaded['matugen'] = nil
    require('matugen').setup()
  end)
)

return M
