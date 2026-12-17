# Follow the Windows light/dark mode: a scheduled task starts ~/.config/theme-watch.ps1 at
# logon, which re-syncs the themed apps whenever the mode changes. The mode itself is switched
# elsewhere (PowerToys Light Switch, Settings). chezmoi re-runs this whenever the file changes.
# Turn it off: Disable-ScheduledTask -TaskPath '\dotfiles\' -TaskName 'Theme watch'

$script = Join-Path $HOME '.config\theme-watch.ps1'
$pwsh = (Get-Command pwsh -ErrorAction SilentlyContinue).Source
if (-not $pwsh) {
    Write-Host 'theme-watch: pwsh not found, skipping'
    exit 0
}
$user = "$env:USERDOMAIN\$env:USERNAME"

try {
    # the old time-based switcher (07:00 light / 18:00 dark) is replaced by PowerToys
    Unregister-ScheduledTask -TaskPath '\dotfiles\' -TaskName 'Theme auto' -Confirm:$false -ErrorAction SilentlyContinue

    # conhost --headless: no console window for the long-running watcher
    $action = New-ScheduledTaskAction -Execute 'conhost.exe' `
        -Argument "--headless `"$pwsh`" -NoProfile -NonInteractive -File `"$script`""
    $trigger = New-ScheduledTaskTrigger -AtLogOn -User $user
    $settings = New-ScheduledTaskSettingsSet -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries `
        -ExecutionTimeLimit ([TimeSpan]::Zero) -MultipleInstances IgnoreNew
    $principal = New-ScheduledTaskPrincipal -UserId $user -LogonType Interactive -RunLevel Limited
    Register-ScheduledTask -TaskPath '\dotfiles\' -TaskName 'Theme watch' -Action $action -Trigger $trigger `
        -Settings $settings -Principal $principal -Force | Out-Null
    # start it now rather than at the next logon (IgnoreNew: no second copy if it already runs)
    Start-ScheduledTask -TaskPath '\dotfiles\' -TaskName 'Theme watch'
    Write-Host 'theme-watch: registered, following the Windows mode'
} catch {
    Write-Host "theme-watch: failed: $_"
}
exit 0
