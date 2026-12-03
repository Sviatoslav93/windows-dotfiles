# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## What this is

Windows dotfiles managed by [chezmoi](https://chezmoi.io), plus a separate, non-chezmoi WSL (Ubuntu) half under `wsl/`. There is no build or test suite; "running" the repo means applying it.

## Commands

```powershell
chezmoi diff                 # preview what apply would change in $HOME
chezmoi apply                # write configs + run the run_* scripts
chezmoi apply <target-path>  # apply a single file, e.g. ~/.config/starship.toml
chezmoi re-add               # copy changes made in an app's UI back into the repo
chezmoi execute-template < dot_config/git/config.tmpl   # render a template to check it

wsl -d Ubuntu -- bash /mnt/d/windows-dotfiles/wsl/setup.sh   # (re)apply the WSL side
```

## How the repo maps to the machine

- **chezmoi naming**: paths in the repo mirror `$HOME` (`AppData/...`, `Documents/...`); `dot_` → `.`, `.tmpl` files are Go templates rendered at apply time. `.chezmoi.toml.tmpl` sets `sourceDir` to wherever `chezmoi init --source <dir>` pointed (the checkout may be on any drive, so don't hardcode `D:`) and runs `.ps1` scripts with `pwsh -NoProfile`, so PowerShell 7 must be installed before the first apply. The README examples use `D:\windows-dotfiles` (WSL: `/mnt/d/...`); adjust the drive to the real checkout.
- **`.chezmoiignore`** excludes `winget/`, `wsl/`, README, LICENSE, `.gitattributes` — these are source-only, never copied into `$HOME`.
- **Scripts run in numbered order** around the file writes: `10-winget` (before; `run_onchange_`, re-runs only when the embedded sha256 of `winget/packages.json` changes) → files written → `20-pwsh-modules` (`run_once_`) → `30-windows-settings` (`run_onchange_`) → `40-wsl` (`run_after_`, every apply, exits early once a distro exists; needs admin). Scripts deliberately `exit 0` on non-fatal failures so one step doesn't abort the apply.
- **Templating patterns**: git commit signing is conditional on `stat ~/.ssh/id_ed25519.pub` in `dot_config/git/config.tmpl`; Alacritty's main config is a template only to inject the absolute home path into `import`.
- **Adding an app**: add it to `winget/packages.json` (winget import format); the next apply installs it.
- **`dot_claude/settings.json`** is the only tracked file from `~/.claude` — never add anything else from that folder or `~/.claude.json` (tokens, history).

## WSL side (`wsl/`)

- Not managed by chezmoi. `wsl/setup.sh` installs tools (apt + GitHub release binaries into `~/.local/bin`, antidote for zsh plugins, Neovim 0.11+ because the config uses `vim.lsp.config`) and then `cp -r wsl/home/. ~`. It is idempotent; re-run after editing anything in `wsl/home/`.
- WSL commit signing is done differently from Windows: `setup.sh` writes `~/.config/git/signing` only if a key exists in WSL.
- `.gitattributes` forces LF for `wsl/**`; keep it that way (bash/zsh break on CRLF). Windows-side files use mixed endings and git has `autocrlf = false`, so don't normalize line endings unintentionally.
- The Windows and WSL copies of nvim, starship, lazygit, zellij and git configs are **independent copies that have diverged** (both now use Catppuccin Mocha/Latte, switched by `dot_config/theme-sync.ps1` on Windows and `wsl/home/.config/zsh/theme.zsh` in WSL, but other settings differ). Changing one does not change the other; ask before mirroring an edit across both. Both originate from the Linux dotfiles repo (github.com/Sviatoslav93/dotfiles).

## Neovim config structure

`init.lua` (both copies) branches on `vim.g.vscode`: inside the VSCode Neovim extension it loads only `lua/code/{options,keymaps,plugins}.lua` (minimal textobject/motion plugins, no highlighting); otherwise it loads the full config (`options`, `keymaps`, `plugins`, `lsp`, `colorscheme`). Plugins are managed by lazy.nvim and install on first launch; on Windows, treesitter parsers compile with zig.
