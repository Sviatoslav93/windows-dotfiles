# theme-auto: light mode during the day, dark mode in the evening. Run by the scheduled task
# "\dotfiles\Theme auto" (registered by run_onchange_after_55-theme-schedule.ps1) at the two
# switch times, at logon and on unlock; changing the times there re-registers the task.
# Only the Windows mode changes (apps and taskbar, via theme-set.ps1, so every themed app
# follows); the theme itself (catppuccin, vesper, ...) stays as chosen with `theme <name>`.
param(
    [string]$Light = '07:00',   # switch to light at
    [string]$Dark = '18:00'     # switch to dark at
)

# (+30 s so a trigger that fires a moment early still lands on the new side)
$now = (Get-Date).AddSeconds(30).TimeOfDay
$want = if ($now -ge [TimeSpan]$Light -and $now -lt [TimeSpan]$Dark) { 'light' } else { 'dark' }

$key = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Themes\Personalize'
$p = Get-ItemProperty $key -ErrorAction SilentlyContinue
$wantLight = $want -eq 'light'
if (($p.AppsUseLightTheme -eq 1) -ne $wantLight -or ($p.SystemUsesLightTheme -eq 1) -ne $wantLight) {
    & (Join-Path $PSScriptRoot 'theme-set.ps1') $want | Out-Null
}
