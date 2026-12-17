# theme-set: change the theme, then re-sync the apps.
#
#   theme-set.ps1                      print "<theme> <mode>"
#   theme-set.ps1 catppuccin|rose-pine|github|kanagawa|vesper choose the theme (HKCU\Software\dotfiles\Theme)
#
# Used by the `theme` function in the PowerShell profile and in WSL zsh (via pwsh.exe), so
# both sides share one implementation. The dark/light mode is the Windows app mode
# (AppsUseLightTheme), switched outside the dotfiles (PowerToys Light Switch, Settings);
# theme-watch.ps1 re-syncs when it changes.
param([ValidateSet('catppuccin', 'rose-pine', 'github', 'kanagawa', 'vesper')][string]$Arg)

switch ($Arg) {
    { $_ -in 'catppuccin', 'rose-pine', 'github', 'kanagawa', 'vesper' } {
        # (no -Force: on an existing registry key it would wipe the key's values)
        if (-not (Test-Path 'HKCU:\Software\dotfiles')) { New-Item 'HKCU:\Software\dotfiles' | Out-Null }
        Set-ItemProperty 'HKCU:\Software\dotfiles' -Name Theme -Value $Arg -Type String
    }
}

# Re-sync (also prints "<theme> <mode>").
& (Join-Path $PSScriptRoot 'theme-sync.ps1')
