-- The theme picked by theme-sync / theme.zsh ($DOTFILES_THEME: catppuccin | rose-pine | github | kanagawa | vesper)
-- and the colorscheme name for the current 'background' (dark/light).
local M = {}

local env = vim.env.DOTFILES_THEME
local known = { ["rose-pine"] = true, github = true, kanagawa = true, vesper = true }
M.name = known[env] and env or "catppuccin"

-- catppuccin, rose-pine and kanagawa pick their variant from 'background' themselves;
-- github has a colorscheme per variant; vesper is dark-only, so light mode uses GitHub Light.
function M.scheme()
  if M.name == "vesper" then
    return vim.o.background == "light" and "github_light_default" or "vesper"
  end
  if M.name == "github" then
    return vim.o.background == "light" and "github_light_default" or "github_dark_default"
  end
  return M.name
end

-- Is one of this theme's colorschemes the active one?
function M.active()
  if M.name == "vesper" then
    local cur = vim.g.colors_name or ""
    return cur == "vesper" or cur == "github_light_default"
  end
  local prefix = M.name == "github" and "github_" or M.name
  return (vim.g.colors_name or ""):sub(1, #prefix) == prefix
end

return M
