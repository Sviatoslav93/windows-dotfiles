# theme-sync: point every themed app at the current theme (catppuccin | rose-pine | github | kanagawa | vesper) in the
# variant that matches the Windows app mode (dark/light). Prints "<theme> <mode>".
#
# State lives in HKCU so the WSL side (~/.config/zsh/theme.zsh) reads the same values:
#   mode : HKCU\Software\Microsoft\Windows\CurrentVersion\Themes\Personalize\AppsUseLightTheme
#   theme: HKCU\Software\dotfiles\Theme   (missing = catppuccin)
# Change them with the `theme` command (~/.config/theme-set.ps1), not by hand.
#
# Runs from the PowerShell profile (every new shell) and after `chezmoi apply`.
# Override for one run: ~/.config/theme-sync.ps1 -Mode light -Theme rose-pine
#
# Apps that switch dark/light on their own and only need their names rewritten here:
# Windows Terminal (colorScheme/theme dark+light), Zellij (theme_dark/theme_light),
# Warp (selected_system_themes), Neovim (picks the scheme from $env:DOTFILES_THEME, the variant from 'background').
param(
    [ValidateSet('auto', 'dark', 'light')][string]$Mode = 'auto',
    [ValidateSet('auto', 'catppuccin', 'rose-pine', 'github', 'kanagawa', 'vesper')][string]$Theme = 'auto'
)

# Names each app uses for a theme's dark / light variant.
$Themes = @{
    'catppuccin' = @{
        dark  = @{ bat = 'Catppuccin Mocha'; delta = 'catppuccin-mocha'; yazi = 'catppuccin-mocha'; starship = 'catppuccin_mocha'; wt = 'Catppuccin Mocha' }
        light = @{ bat = 'Catppuccin Latte'; delta = 'catppuccin-latte'; yazi = 'catppuccin-latte'; starship = 'catppuccin_latte'; wt = 'Catppuccin Latte' }
    }
    'rose-pine'  = @{
        dark  = @{ bat = 'rose-pine'; delta = 'rose-pine'; yazi = 'rose-pine'; starship = 'rose_pine_main'; wt = 'rose-pine' }
        light = @{ bat = 'rose-pine-dawn'; delta = 'rose-pine-dawn'; yazi = 'rose-pine-dawn'; starship = 'rose_pine_dawn'; wt = 'rose-pine-dawn' }
    }
    # GitHub Dark Default / Light Default. bat has no GitHub dark, so dark syntax uses
    # Visual Studio Dark+; no yazi flavor exists, so yazi keeps its built-in colours ('').
    'github'     = @{
        dark  = @{ bat = 'Visual Studio Dark+'; delta = 'github-dark'; yazi = ''; starship = 'github_dark'; wt = 'github-dark' }
        light = @{ bat = 'GitHub'; delta = 'github-light'; yazi = ''; starship = 'github_light'; wt = 'github-light' }
    }
    # Kanagawa Wave / Lotus (Dragon, the third variant, isn't used)
    'kanagawa'   = @{
        dark  = @{ bat = 'kanagawa'; delta = 'kanagawa-wave'; yazi = 'kanagawa'; starship = 'kanagawa_wave'; wt = 'Kanagawa Wave' }
        light = @{ bat = 'kanagawa-lotus'; delta = 'kanagawa-lotus'; yazi = 'kanagawa-lotus'; starship = 'kanagawa_lotus'; wt = 'Kanagawa Lotus' }
    }
    # Vesper is dark-only: light mode is GitHub Light. No yazi flavor exists ('').
    'vesper'     = @{
        dark  = @{ bat = 'vesper'; delta = 'vesper'; yazi = ''; starship = 'vesper'; wt = 'Vesper' }
        light = @{ bat = 'GitHub'; delta = 'github-light'; yazi = ''; starship = 'github_light'; wt = 'github-light' }
    }
}

if ($Mode -eq 'auto') {
    $key = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Themes\Personalize'
    $light = (Get-ItemProperty $key -Name AppsUseLightTheme -ErrorAction SilentlyContinue).AppsUseLightTheme
    $Mode = if ($light -eq 1) { 'light' } else { 'dark' }
}
if ($Theme -eq 'auto') {
    # (read into another variable: $Theme keeps its ValidateSet, so assigning it $null or an
    # unknown name would throw)
    $saved = (Get-ItemProperty 'HKCU:\Software\dotfiles' -Name Theme -ErrorAction SilentlyContinue).Theme
    $Theme = if ($Themes.ContainsKey("$saved")) { $saved } else { 'catppuccin' }
}
$t = $Themes[$Theme][$Mode]

# Write only when the content changes, so live-reloading apps (Alacritty, WT) don't flicker
# on every new shell.
function Set-ContentIfChanged([string]$Path, [string]$Text) {
    if ((Test-Path $Path) -and ((Get-Content $Path -Raw) -eq $Text)) { return }
    New-Item -ItemType Directory -Force (Split-Path $Path) | Out-Null
    [IO.File]::WriteAllText($Path, $Text)
}
# <dir>/themes/<theme>-<mode>.<ext> -> <dir>/theme.<ext>
function Copy-Variant([string]$Dir, [string]$Ext) {
    $src = Join-Path $Dir "themes\$Theme-$Mode.$Ext"
    if (Test-Path $src) { Set-ContentIfChanged (Join-Path $Dir "theme.$Ext") (Get-Content $src -Raw) }
}

# Alacritty imports theme.toml; lazygit merges theme.yml via LG_CONFIG_FILE.
Copy-Variant "$env:APPDATA\alacritty" 'toml'
Copy-Variant "$env:LOCALAPPDATA\lazygit" 'yml'

# Zellij: config.kdl names "sync-dark"/"sync-light"; write both from themes-src/ under
# those names, and zellij picks one from the terminal's background.
$zellij = "$env:APPDATA\Zellij\config"
foreach ($m in 'dark', 'light') {
    $src = "$zellij\themes-src\$Theme-$m.kdl"
    if (Test-Path $src) {
        $kdl = (Get-Content $src -Raw) -replace '(?m)^(themes \{\s*\n\s*)[\w-]+', "`${1}sync-$m"
        Set-ContentIfChanged "$zellij\themes\sync-$m.kdl" $kdl
    }
}

# Windows Terminal: every {"dark": …, "light": …} pair (profile colorSchemes and the window
# theme) names the current theme's schemes; WT reloads settings.json live. This edits a
# chezmoi-managed file, so `chezmoi diff` shows it while a non-default theme is active.
$wt = "$env:LOCALAPPDATA\Packages\Microsoft.WindowsTerminal_8wekyb3d8bbwe\LocalState\settings.json"
if (Test-Path $wt) {
    $d = $Themes[$Theme].dark.wt; $l = $Themes[$Theme].light.wt
    $json = (Get-Content $wt -Raw) -replace '("dark":\s*)"[^"]*"(,\s*"light":\s*)"[^"]*"', "`${1}`"$d`"`${2}`"$l`""
    Set-ContentIfChanged $wt $json
}

# Files (files-community, Store app): its appearance settings are plain JSON keys; set the
# mode and the background colours (window, sidebar, file area, address bar) per variant.
# Files reads them at startup, so restart it to see a change. Skipped when Files isn't installed.
$FilesColors = @{
    'catppuccin' = @{ dark  = '#FF11111B', '#181825', '#1e1e2e', '#1e1e2e'   # crust/mantle/base
                      light = '#FFDCE0E8', '#e6e9ef', '#eff1f5', '#eff1f5' }
    'rose-pine'  = @{ dark  = '#FF191724', '#191724', '#1f1d2e', '#26233a'   # base/base/surface/overlay
                      light = '#FFF2E9E1', '#faf4ed', '#fffaf3', '#faf4ed' }
    'github'     = @{ dark  = '#FF010409', '#010409', '#0d1117', '#161b22'   # inset/inset/default/subtle
                      light = '#FFF6F8FA', '#f6f8fa', '#ffffff', '#f6f8fa' }
    'kanagawa'   = @{ dark  = '#FF16161D', '#1a1a22', '#1f1f28', '#1f1f28'   # sumiInk0/2/3/3
                      light = '#FFE4D794', '#e7dba0', '#f2ecbc', '#f2ecbc' }  # lotusWhite5/4/3/3
    'vesper'     = @{ dark  = '#FF101010', '#101010', '#161616', '#161616'   # bg/bg/bgDark/bgDark
                      light = '#FFF6F8FA', '#f6f8fa', '#ffffff', '#f6f8fa' }  # = github light
}
$files = "$env:LOCALAPPDATA\Packages\Files_1y0xx7n9077q4\LocalState\settings\user_settings.json"
if (Test-Path $files) {
    $c = $FilesColors[$Theme][$Mode]
    $values = [ordered]@{
        AppThemeMode                     = (Get-Culture).TextInfo.ToTitleCase($Mode)   # Dark / Light
        AppThemeBackgroundColor          = $c[0]
        AppThemeSidebarBackgroundColor   = $c[1]
        AppThemeFileAreaBackgroundColor  = $c[2]
        AppThemeAddressBarBackgroundColor = $c[3]
    }
    $json = Get-Content $files -Raw
    foreach ($k in $values.Keys) {
        $json = $json -replace "(`"$k`":\s*)`"[^`"]*`"", "`${1}`"$($values[$k])`""
    }
    Set-ContentIfChanged $files $json
}

# herdr (terminal workspace manager): rewrite the [theme] part of its config.toml. auto_switch
# follows the terminal's light/dark on its own; theme-sync only changes which pair it switches
# between. herdr has no GitHub theme, so github is one-dark/one-light with every colour
# overridden from GitHub's Primer palette.
$HerdrNames = @{
    'catppuccin' = @{ dark = 'catppuccin'; light = 'catppuccin-latte' }
    'rose-pine'  = @{ dark = 'rose-pine'; light = 'rose-pine-dawn' }
    'github'     = @{ dark = 'one-dark'; light = 'one-light' }
    'kanagawa'   = @{ dark = 'kanagawa'; light = 'kanagawa-lotus' }
    'vesper'     = @{ dark = 'vesper'; light = 'one-light' }   # light: GitHub Light, as github
}
$HerdrCustom = @{
    'github' = @{
        dark  = [ordered]@{
            accent = '#58a6ff'; panel_bg = '#0d1117'; sidebar_bg = '#010409'; active_row_bg = '#161b22'
            selection_bg = '#1f3a5f'; surface0 = '#161b22'; surface1 = '#21262d'; surface_dim = '#010409'
            overlay0 = '#484f58'; overlay1 = '#6e7681'; text = '#e6edf3'; subtext0 = '#8b949e'
            mauve = '#bc8cff'; green = '#3fb950'; yellow = '#d29922'; red = '#ff7b72'; blue = '#58a6ff'
            teal = '#39c5cf'; peach = '#ffa657'
        }
        light = [ordered]@{
            accent = '#0969da'; panel_bg = '#ffffff'; sidebar_bg = '#f6f8fa'; active_row_bg = '#eaeef2'
            selection_bg = '#ddf4ff'; surface0 = '#f6f8fa'; surface1 = '#eaeef2'; surface_dim = '#f6f8fa'
            overlay0 = '#8c959f'; overlay1 = '#6e7781'; text = '#1f2328'; subtext0 = '#656d76'
            mauve = '#8250df'; green = '#1a7f37'; yellow = '#9a6700'; red = '#cf222e'; blue = '#0969da'
            teal = '#1b7c83'; peach = '#bc4c00'
        }
    }
}
$HerdrCustom['vesper'] = @{ light = $HerdrCustom['github'].light }
$herdr = "$env:APPDATA\herdr\config.toml"
if (Test-Path $herdr) {
    $n = $HerdrNames[$Theme]
    $block = "[theme]`nname = `"$($n[$Mode])`"`nauto_switch = true`ndark_name = `"$($n.dark)`"`nlight_name = `"$($n.light)`"`n"
    if ($HerdrCustom.ContainsKey($Theme)) {
        foreach ($m in 'dark', 'light') {
            if (-not $HerdrCustom[$Theme].ContainsKey($m)) { continue }
            $block += "`n[theme.custom.$m]`n"
            foreach ($e in $HerdrCustom[$Theme][$m].GetEnumerator()) { $block += "$($e.Key) = `"$($e.Value)`"`n" }
        }
    }
    $toml = Get-Content $herdr -Raw
    # drop every [theme] / [theme.*] table, then append the new ones
    $rest = ([regex]::Replace($toml, '(?ms)^\[theme(\.[\w.]+)?\][^\n]*\n.*?(?=^\[|\z)', '')).TrimEnd()
    $new = if ($rest) { "$rest`n`n$block" } else { $block }
    if ($new -ne $toml) {
        [IO.File]::WriteAllText($herdr, $new)
        if ((Get-Process herdr -ErrorAction SilentlyContinue) -and (Get-Command herdr -ErrorAction SilentlyContinue)) {
            herdr server reload-config *> $null
        }
    }
}

# herdr-app (desktop): settings.json names a theme per appearance (files from
# ~/.config/herdr-app/themes, which chezmoi installs). Its theme picker, kept in
# layouts/.state (not to be edited), overrides settings.json, so while the app runs the
# picker is set too, through the app's own app.theme command, once per change.
$HerdrApp = @{
    'catppuccin' = @{ dark = 'catppuccin-mocha'; light = 'catppuccin-latte' }
    'rose-pine'  = @{ dark = 'rose-pine'; light = 'rose-pine-dawn' }
    'github'     = @{ dark = 'github-dark'; light = 'github-light' }
    'kanagawa'   = @{ dark = 'kanagawa-wave'; light = 'kanagawa-lotus' }
    'vesper'     = @{ dark = 'vesper'; light = 'github-light' }
}
$happ = "$HOME\.config\herdr-app\settings.json"
if (Test-Path $happ) {
    $n = $HerdrApp[$Theme]
    $json = Get-Content $happ -Raw
    foreach ($m in 'light', 'dark') {
        $json = $json -replace "(`"theme`":\s*\{[^}]*?`"$m`":\s*)`"[^`"]*`"", "`${1}`"$($n[$m])`""
    }
    Set-ContentIfChanged $happ $json
    $stamp = "$HOME\.cache\herdr-app-theme"
    $want = "$($n.dark),$($n.light)"
    $have = if (Test-Path $stamp) { (Get-Content $stamp -Raw).Trim() } else { '' }
    if ($have -ne $want -and (Get-Process herdr-app -ErrorAction SilentlyContinue) -and (Get-Command herdr-app -ErrorAction SilentlyContinue)) {
        herdr-app do app.theme "{`"name`":`"$($n.dark)`"}" *> $null
        herdr-app do app.theme "{`"name`":`"$($n.light)`"}" *> $null
        if ($LASTEXITCODE -eq 0) { Set-ContentIfChanged $stamp $want }
    }
}

# Warp: follows the Windows dark/light mode on its own (system_theme); rewrite the pair it
# switches between to the theme files chezmoi installs into its themes folder. Warp reloads
# settings.toml live. The file isn't tracked by chezmoi; Warp's own settings sync uploads it.
$warp = "$env:LOCALAPPDATA\warp\Warp\config\settings.toml"
if (Test-Path $warp) {
    $pair = foreach ($m in 'dark', 'light') {
        $file = "$env:APPDATA\warp\Warp\data\themes\$Theme-$m.yaml"
        $name = if (Test-Path $file) { ((Select-String -Path $file -Pattern '^name:\s*["'']?(.+?)["'']?\s*$' | Select-Object -First 1).Matches.Groups[1].Value).Trim() }
        "$m = { custom = { name = `"$name`", path = '$file' } }"
    }
    $line = "selected_system_themes = { $($pair -join ', ') }`n"
    $toml = Get-Content $warp -Raw
    # the key may be written inline or spread over several indented lines ending in "}"
    $new = [regex]::Replace($toml, '(?ms)^selected_system_themes\s*=.*?(?=^[ \t]*\r?$|^\[|^\w+\s*=)', $line)
    Set-ContentIfChanged $warp $new
}

# yazi: point theme.toml at the matching flavor (installed into flavors/ by
# run_after_45-yazi-flavors). dark and light get the same flavor so yazi doesn't rely on
# detecting the terminal background.
Set-ContentIfChanged "$env:APPDATA\yazi\config\theme.toml" "[flavor]`ndark = `"$($t.yazi)`"`nlight = `"$($t.yazi)`"`n"

# delta (git pager): git config includes ~/.config/git/theme, which picks a feature from
# ~/.config/delta/{catppuccin,rose-pine,github,kanagawa,vesper}.gitconfig and the bat theme for syntax.
Set-ContentIfChanged "$HOME\.config\git\theme" "[delta]`n`tfeatures = $($t.delta)`n`tsyntax-theme = $($t.bat)`n"

# starship has no dark/light switch: render a copy of the config with the matching palette;
# the profile points STARSHIP_CONFIG at it.
$starship = "$HOME\.config\starship.toml"
if (Test-Path $starship) {
    $text = (Get-Content $starship -Raw) -replace "(?m)^palette = .*$", "palette = '$($t.starship)'"
    Set-ContentIfChanged "$HOME\.cache\starship\starship.toml" $text
}

# Mouse cursors (Bibata, installed by run_onchange_after_35-cursors): black Classic in light
# mode, white Ice in dark mode, so the pointer contrasts with the page. Same for every theme.
# Rewritten only when the scheme name changes, since reloading cursors makes them blink.
$cursorSet = @{ light = 'Bibata-Modern-Classic'; dark = 'Bibata-Modern-Ice' }[$Mode]
$cursorDir = "$env:LOCALAPPDATA\Cursors\$cursorSet"
$cursors = 'HKCU:\Control Panel\Cursors'
if ((Test-Path "$cursorDir\Pointer.cur") -and (Get-ItemProperty $cursors).'(default)' -ne $cursorSet) {
    # Windows role -> file; the order is the one a scheme string under Cursors\Schemes uses.
    $roles = [ordered]@{
        Arrow = 'Pointer.cur'; Help = 'Help.cur'; AppStarting = 'Work.ani'; Wait = 'Busy.ani'
        Crosshair = 'Cross.cur'; IBeam = 'Text.cur'; NWPen = 'Handwriting.cur'; No = 'Unavailable.cur'
        SizeNS = 'Vert.cur'; SizeWE = 'Horz.cur'; SizeNWSE = 'Dgn1.cur'; SizeNESW = 'Dgn2.cur'
        SizeAll = 'Move.cur'; UpArrow = 'Alternate.cur'; Hand = 'Link.cur'; Pin = 'Pin.cur'; Person = 'Person.cur'
    }
    $paths = foreach ($r in $roles.Keys) {
        $p = "%LOCALAPPDATA%\Cursors\$cursorSet\$($roles[$r])"   # REG_EXPAND_SZ, like the built-in schemes
        Set-ItemProperty $cursors -Name $r -Value $p -Type ExpandString
        $p
    }
    Set-ItemProperty $cursors -Name '(default)' -Value $cursorSet
    Set-ItemProperty $cursors -Name 'Scheme Source' -Value 1 -Type DWord   # 1 = user scheme
    if (-not (Test-Path "$cursors\Schemes")) { New-Item "$cursors\Schemes" | Out-Null }
    Set-ItemProperty "$cursors\Schemes" -Name $cursorSet -Value ($paths -join ',') -Type ExpandString
    # SPI_SETCURSORS with SPIF_SENDCHANGE: reload the cursors now.
    if (-not ('DotfilesCursors.Native' -as [type])) {
        Add-Type -Namespace DotfilesCursors -Name Native -MemberDefinition '[DllImport("user32.dll")] public static extern bool SystemParametersInfo(uint a, uint b, IntPtr c, uint d);'
    }
    [DotfilesCursors.Native]::SystemParametersInfo(0x57, 0, [IntPtr]::Zero, 2) | Out-Null
}

# For the calling shell (the profile runs this script in-process) and the programs it starts.
$env:DOTFILES_THEME = $Theme
$env:BAT_THEME = $t.bat

"$Theme $Mode"
