# theme-set: change the dark/light mode or the theme, then re-sync the apps.
#
#   theme-set.ps1                      print "<theme> <mode>"
#   theme-set.ps1 dark|light|toggle    flip the Windows mode (apps and system: taskbar, Start)
#   theme-set.ps1 catppuccin|rose-pine|github|kanagawa|vesper choose the theme (HKCU\Software\dotfiles\Theme)
#
# Used by the `theme` function in the PowerShell profile and in WSL zsh (via pwsh.exe), so
# both sides share one implementation. The app mode (AppsUseLightTheme) is what the apps and
# theme-sync read; the system mode (SystemUsesLightTheme: taskbar, Start, Action Center) is
# set to match, as the Settings app's "Choose your mode" does.
param([ValidateSet('dark', 'light', 'toggle', 'catppuccin', 'rose-pine', 'github', 'kanagawa', 'vesper')][string]$Arg)

$personalize = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Themes\Personalize'

switch ($Arg) {
    { $_ -in 'dark', 'light', 'toggle' } {
        $isLight = (Get-ItemProperty $personalize -Name AppsUseLightTheme -ErrorAction SilentlyContinue).AppsUseLightTheme -eq 1
        $light = switch ($Arg) { 'dark' { $false } 'light' { $true } 'toggle' { -not $isLight } }
        Set-ItemProperty $personalize -Name AppsUseLightTheme -Value ([int]$light) -Type DWord
        Set-ItemProperty $personalize -Name SystemUsesLightTheme -Value ([int]$light) -Type DWord
        # Writing the value alone doesn't notify anyone; this is what Settings broadcasts, so
        # Windows Terminal, Explorer and other apps switch right away.
        if (-not ('DotfilesTheme.Native' -as [type])) {
            Add-Type -Namespace DotfilesTheme -Name Native -MemberDefinition @'
[DllImport("user32.dll", CharSet = CharSet.Unicode)]
public static extern IntPtr SendMessageTimeout(IntPtr hWnd, uint Msg, UIntPtr wParam, string lParam,
    uint fuFlags, uint uTimeout, out UIntPtr lpdwResult);
'@
        }
        $r = [UIntPtr]::Zero
        # HWND_BROADCAST, WM_SETTINGCHANGE, SMTO_ABORTIFHUNG, 1s per window
        [DotfilesTheme.Native]::SendMessageTimeout([IntPtr]0xffff, 0x1A, [UIntPtr]::Zero, 'ImmersiveColorSet', 2, 1000, [ref]$r) | Out-Null
    }
    { $_ -in 'catppuccin', 'rose-pine', 'github', 'kanagawa', 'vesper' } {
        # (no -Force: on an existing registry key it would wipe the key's values)
        if (-not (Test-Path 'HKCU:\Software\dotfiles')) { New-Item 'HKCU:\Software\dotfiles' | Out-Null }
        Set-ItemProperty 'HKCU:\Software\dotfiles' -Name Theme -Value $Arg -Type String
    }
}

# Re-sync (also prints "<theme> <mode>").
& (Join-Path $PSScriptRoot 'theme-sync.ps1')
