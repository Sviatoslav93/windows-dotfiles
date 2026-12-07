-- The theme picked by theme-sync / theme.zsh ($DOTFILES_THEME: catppuccin | rose-pine | github)
-- and the colorscheme name for the current 'background' (dark/light).
local M = {}

local env = vim.env.DOTFILES_THEME
M.name = (env == "rose-pine" or env == "github") and env or "catppuccin"

-- catppuccin and rose-pine pick their variant from 'background' themselves;
-- github has a colorscheme per variant.
function M.scheme()
  if M.name == "github" then
    return vim.o.background == "light" and "github_light_default" or "github_dark_default"
  end
  return M.name
end

-- Is one of this theme's colorschemes the active one?
function M.active()
  local prefix = M.name == "github" and "github_" or M.name
  return (vim.g.colors_name or ""):sub(1, #prefix) == prefix
end

return M
