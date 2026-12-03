-- catppuccin applies the theme in lua/plugins.lua (priority 1000).
-- Fallback if the plugin is missing or :colorscheme catppuccin fails.
local theme = "catppuccin"
local fallback = "habamax"
if not (vim.g.colors_name or ""):match("^catppuccin") then
  local ok = pcall(vim.cmd.colorscheme, theme)
  if not ok then
    ok = pcall(vim.cmd.colorscheme, fallback)
    if not ok then
      vim.notify("Colorscheme '" .. theme .. "' and fallback '" .. fallback .. "' failed.", vim.log.levels.WARN)
      pcall(vim.cmd.colorscheme, "default")
    end
  end
end

-- main editor uses the terminal background (the same Catppuccin base);
-- floats keep the theme's own opaque NormalFloat/FloatBorder groups.
local function clear_normal_bg()
  vim.api.nvim_set_hl(0, "Normal", { bg = "none" })
end
clear_normal_bg()
local group = vim.api.nvim_create_augroup("ThemeFollow", { clear = true })
vim.api.nvim_create_autocmd("ColorScheme", { group = group, callback = clear_normal_bg })
-- Switch Mocha <-> Latte when 'background' flips (e.g. the terminal reports a new mode).
vim.api.nvim_create_autocmd("OptionSet", {
  group = group,
  pattern = "background",
  callback = function()
    if (vim.g.colors_name or ""):match("^catppuccin") then
      vim.cmd.colorscheme("catppuccin")
    end
  end,
})
