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

- **chezmoi naming**: paths in the repo mirror `$HOME` (`AppData/...`, `dot_config/...`); `dot_` → `.`, `.tmpl` files are Go templates rendered at apply time. `.chezmoi.toml.tmpl` sets `sourceDir` to wherever `chezmoi init --source <dir>` pointed (the checkout may be on any drive, so don't hardcode `D:`) and runs `.ps1` scripts with `pwsh -NoProfile`, so PowerShell 7 must be installed before the first apply. The README examples use `D:\windows-dotfiles` (WSL: `/mnt/d/...`); adjust the drive to the real checkout.
- **`.chezmoiignore`** excludes `winget/`, `wsl/`, README, LICENSE, `.gitattributes` — these are source-only, never copied into `$HOME`.
- **Scripts run in numbered order** around the file writes: `10-winget` (before; `run_onchange_`, re-runs only when the embedded sha256 of `winget/packages.json` changes) → files written → `20-pwsh-modules` (`run_once_`) → `25-pwsh-profile` (every apply; writes a stub at the real `$PROFILE`, since Documents may be redirected to OneDrive, and backs up any non-stub profile there to `.bak`) → `30-windows-settings` (`run_onchange_`) → `35-cursors` (`run_onchange_`; downloads Bibata Modern Classic + Ice into `%LOCALAPPDATA%\Cursors\<set>`, clears the scheme name so theme-sync re-applies) → `40-wsl` (`run_after_`, every apply, exits early once a distro exists; needs admin) → `45/46` yazi flavors / bat themes → `50-theme-sync` → `55-theme-watch` (`run_onchange_`, registers the mode-watcher task). Scripts deliberately `exit 0` on non-fatal failures so one step doesn't abort the apply.
- **Templating patterns**: git commit signing is conditional on `stat ~/.ssh/id_ed25519.pub` in `dot_config/git/config.tmpl`; Alacritty's main config is a template only to inject the absolute home path into `import`.
- **Adding an app**: add it to `winget/packages.json` (winget import format); the next apply installs it.
- **`dot_claude/settings.json`** is the only tracked file from `~/.claude` — never add anything else from that folder or `~/.claude.json` (tokens, history).

## WSL side (`wsl/`)

- Not managed by chezmoi. `wsl/setup.sh` installs tools (apt + GitHub release binaries into `~/.local/bin`, antidote for zsh plugins, Neovim 0.11+ because the config uses `vim.lsp.config`) and then `cp -r wsl/home/. ~`. It is idempotent; re-run after editing anything in `wsl/home/`.
- WSL commit signing is done differently from Windows: `setup.sh` writes `~/.config/git/signing` only if a key exists in WSL.
- `.gitattributes` forces LF for `wsl/**`; keep it that way (bash/zsh break on CRLF). Windows-side files use mixed endings and git has `autocrlf = false`, so don't normalize line endings unintentionally.
- The Windows and WSL copies of nvim, starship, lazygit, zellij and git configs are **independent copies that have diverged** (both share the theme setup below, but other settings differ). Changing one does not change the other; ask before mirroring an edit across both. Both originate from the Linux dotfiles repo (github.com/Sviatoslav93/dotfiles).

## Themes

Five themes (`catppuccin`: Mocha/Latte, `rose-pine`: main/dawn, `github`: Dark Default/Light Default, `kanagawa`: Wave/Lotus, `vesper`: dark only), each in a dark and light variant. GitHub has no bat dark theme (uses `Visual Studio Dark+`) and no yazi flavor (yazi keeps its defaults); its lazygit, zellij and delta files are hand-written from Primer colours. Kanagawa's Alacritty and WT schemes come from kanagawa.nvim's `extras/`, its yazi flavors from `dangooddd/kanagawa` and `muratoffalex/kanagawa-lotus` (`ya pkg`), its bat themes from kanagawa.nvim's tmTheme and the lotus flavor's `tmtheme.xml`; its lazygit, zellij, delta, herdr-app and Warp files are written from the kanagawa.nvim palette (herdr has `kanagawa`/`kanagawa-lotus` built in). Vesper has no light variant, so its light mode is GitHub Light: the `vesper-light.*` files are copies of the `github-light.*` ones, and the tables name GitHub's light entries (nvim: `lua/theme.lua` maps vesper + light to `github_light_default`). Its Warp file is vendored from vladzima/vesper-theme, its bat theme from adriandlam/vesper-bat; there's no yazi flavor; the rest is written from vesper.nvim's palette (herdr has `vesper` built in). State is in HKCU so both sides read it: the mode is the Windows app mode (`AppsUseLightTheme`), the theme is `HKCU\Software\dotfiles\Theme` (missing = catppuccin). The `theme` command (PowerShell profile and zsh) takes `catppuccin|rose-pine|github|kanagawa|vesper`; both call `dot_config/theme-set.ps1` (registry write), then re-sync. The dotfiles never change the Windows mode: PowerToys Light Switch does.

- Following the mode: the scheduled task `\dotfiles\Theme watch` (registered by `run_onchange_after_55-theme-watch.ps1`, which also removes the old `Theme auto` task) starts `dot_config/theme-watch.ps1` at logon via `conhost --headless`; it waits on the `Personalize` key (`RegNotifyChangeKeyValue`) and runs theme-sync whenever `AppsUseLightTheme` changes. Already-open WSL shells re-sync on `theme`.
- `dot_config/theme-sync.ps1` (Windows) and `wsl/home/.config/zsh/theme.zsh` (WSL) hold the per-theme name table and write the live files: `themes/<theme>-<mode>.*` → `theme.*` for Alacritty/lazygit, `themes-src/<theme>-<mode>.kdl` → `themes/sync-{dark,light}.kdl` for zellij (config names `sync-dark`/`sync-light`), `~/.config/git/theme` (delta feature + syntax-theme), yazi `theme.toml`, a starship copy with the palette swapped, and `BAT_THEME`/`DOTFILES_THEME` (nvim reads the latter).
- Mouse cursors: theme-sync sets the Bibata scheme by mode only (Classic/black in light, Ice/white in dark, for every theme), writing the `Control Panel\Cursors` roles and calling `SPI_SETCURSORS` only when the scheme name differs.
- Files (files-community Store app, not tracked by chezmoi): theme-sync sets `AppThemeMode` and four background colours in its live `user_settings.json` (`$FilesColors` table); Files picks them up on restart.
- herdr (Windows only): theme-sync rewrites the `[theme]` tables of `%APPDATA%\herdr\config.toml` (auto_switch between a built-in pair; github = one-dark/one-light plus full `[theme.custom.dark/light]` overrides) and runs `herdr server reload-config`. herdr-app: theme files are tracked in `dot_config/herdr-app/themes/`; theme-sync sets `settings.json`'s `theme` and, because the picker state in `layouts/.state/` (don't edit) overrides it, calls `herdr-app do app.theme` while the app runs (once per change, stamp in `~/.cache/herdr-app-theme`).
- Warp (Windows only): theme files are tracked in `AppData/Roaming/warp/Warp/data/themes/<theme>-<mode>.yaml` (Catppuccin from catppuccin/warp, Rosé Pine and GitHub built from the Alacritty colours). Warp follows the app mode itself (`system_theme`); theme-sync rewrites `selected_system_themes` in the live, untracked `%LOCALAPPDATA%\warp\Warp\config\settings.toml` to point at them by absolute path, with the display name taken from each file's `name:` line (quotes stripped). Warp's own settings sync uploads the change.
- Windows Terminal: theme-sync rewrites every `"dark": …, "light": …` pair in the live `settings.json`, so `chezmoi diff` shows it while a non-default theme is active.
- Starship palettes for other themes reuse Catppuccin's key names so format strings stay theme-neutral.
- Adding a theme: a row in both tables plus a file per app in the layouts above, WT schemes/themes named like the table's `wt` entry, a delta feature, bat theme + yazi flavor downloads (`run_after_45/46`, `setup.sh`), starship palettes, and an nvim plugin (`lua/theme.lua` maps the theme to a colorscheme name).

## Neovim config structure

`init.lua` (both copies) branches on `vim.g.vscode`: inside the VSCode Neovim extension it loads only `lua/code/{options,keymaps,plugins}.lua` (minimal textobject/motion plugins, no highlighting); otherwise it loads the full config (`options`, `keymaps`, `plugins`, `lsp`, `colorscheme`). Plugins are managed by lazy.nvim and install on first launch; on Windows, treesitter parsers compile with zig.
