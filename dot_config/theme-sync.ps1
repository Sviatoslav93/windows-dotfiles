# theme-sync: point every themed app at the Catppuccin flavour that matches the Windows
# app mode (Mocha when dark, Latte when light). Prints the mode it applied ("dark"/"light").
#
# Runs from the PowerShell profile (every new shell) and after `chezmoi apply`.
# Force a mode with: ~/.config/theme-sync.ps1 dark   (or light)
#
# Apps that follow the mode on their own and need nothing here: Windows Terminal
# (colorScheme dark/light), Zellij (theme_dark/theme_light), Neovim (catppuccin "auto").
param([ValidateSet('auto', 'dark', 'light')][string]$Mode = 'auto')

if ($Mode -eq 'auto') {
    $key = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Themes\Personalize'
    $light = (Get-ItemProperty $key -Name AppsUseLightTheme -ErrorAction SilentlyContinue).AppsUseLightTheme
    $Mode = if ($light -eq 1) { 'light' } else { 'dark' }
}
$flavour = if ($Mode -eq 'light') { 'Latte' } else { 'Mocha' }

# Write only when the content changes, so live-reloading apps (Alacritty) don't flicker
# on every new shell.
function Set-ContentIfChanged([string]$Path, [string]$Text) {
    if ((Test-Path $Path) -and ((Get-Content $Path -Raw) -eq $Text)) { return }
    New-Item -ItemType Directory -Force (Split-Path $Path) | Out-Null
    [IO.File]::WriteAllText($Path, $Text)
}
function Copy-Variant([string]$Dir, [string]$Ext) {
    $src = Join-Path $Dir "theme-$Mode.$Ext"
    if (Test-Path $src) { Set-ContentIfChanged (Join-Path $Dir "theme.$Ext") (Get-Content $src -Raw) }
}

# Alacritty imports theme.toml; lazygit merges theme.yml via LG_CONFIG_FILE.
Copy-Variant "$env:APPDATA\alacritty" 'toml'
Copy-Variant "$env:LOCALAPPDATA\lazygit" 'yml'

# yazi: point theme.toml at the matching flavor (installed into flavors/ by
# run_after_45-yazi-flavors). dark and light get the same flavor so yazi doesn't rely on
# detecting the terminal background.
$yazi = "catppuccin-$($flavour.ToLower())"
Set-ContentIfChanged "$env:APPDATA\yazi\config\theme.toml" "[flavor]`ndark = `"$yazi`"`nlight = `"$yazi`"`n"

# delta (git pager): git config includes ~/.config/git/theme, which picks a flavour
# from ~/.config/delta/catppuccin.gitconfig (the catppuccin/delta port).
Set-ContentIfChanged "$HOME\.config\git\theme" "[delta]`n`tfeatures = catppuccin-$($flavour.ToLower())`n"

# starship has no dark/light switch: render a copy of the config with the matching palette;
# the profile points STARSHIP_CONFIG at it.
$starship = "$HOME\.config\starship.toml"
if (Test-Path $starship) {
    $text = (Get-Content $starship -Raw) -replace "(?m)^palette = .*$", "palette = 'catppuccin_$($flavour.ToLower())'"
    Set-ContentIfChanged "$HOME\.cache\starship\starship.toml" $text
}

$Mode
