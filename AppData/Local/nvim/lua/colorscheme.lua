-- The theme (lua/theme.lua) is applied in lua/plugins.lua (priority 1000).
-- Fallback if the plugin is missing or :colorscheme fails.
local theme = require("theme")
local fallback = "habamax"
if not theme.active() then
  local ok = pcall(vim.cmd.colorscheme, theme.scheme())
  if not ok then
    ok = pcall(vim.cmd.colorscheme, fallback)
    if not ok then
      vim.notify("Colorscheme '" .. theme.scheme() .. "' and fallback '" .. fallback .. "' failed.", vim.log.levels.WARN)
      pcall(vim.cmd.colorscheme, "default")
    end
  end
end

-- main editor uses the terminal background (the same theme's base);
-- floats keep the theme's own opaque NormalFloat/FloatBorder groups.
local function clear_normal_bg()
  vim.api.nvim_set_hl(0, "Normal", { bg = "none" })
end
clear_normal_bg()
local group = vim.api.nvim_create_augroup("ThemeFollow", { clear = true })
vim.api.nvim_create_autocmd("ColorScheme", { group = group, callback = clear_normal_bg })
-- Switch dark <-> light variant when 'background' flips (e.g. the terminal reports a new mode).
vim.api.nvim_create_autocmd("OptionSet", {
  group = group,
  pattern = "background",
  callback = function()
    -- (colors_name can be unset here: :set background first reloads the old scheme, and
    -- github's dark scheme clears it when the background no longer matches)
    if vim.g.colors_name == nil or theme.active() then
      vim.cmd.colorscheme(theme.scheme())
    end
  end,
})
