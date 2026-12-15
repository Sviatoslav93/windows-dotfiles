# Automatic light/dark mode: a scheduled task runs ~/.config/theme-auto.ps1 at the two switch
# times, at logon and on unlock (so a PC that was off or asleep at a switch time catches up).
# chezmoi re-runs this whenever the file changes: edit the times here to move the switch.
# Turn it off: Disable-ScheduledTask -TaskPath '\dotfiles\' -TaskName 'Theme auto'
$Light = '07:00'
$Dark = '18:00'

$script = Join-Path $HOME '.config\theme-auto.ps1'
$pwsh = (Get-Command pwsh -ErrorAction SilentlyContinue).Source
if (-not $pwsh) {
    Write-Host 'theme-schedule: pwsh not found, skipping'
    exit 0
}
$user = "$env:USERDOMAIN\$env:USERNAME"

try {
    # conhost --headless: no console window flashes up when the task runs
    $action = New-ScheduledTaskAction -Execute 'conhost.exe' `
        -Argument "--headless `"$pwsh`" -NoProfile -NonInteractive -File `"$script`" -Light $Light -Dark $Dark"
    $unlockClass = Get-CimClass -Namespace 'Root/Microsoft/Windows/TaskScheduler' -ClassName MSFT_TaskSessionStateChangeTrigger
    $triggers = @(
        New-ScheduledTaskTrigger -Daily -At $Light
        New-ScheduledTaskTrigger -Daily -At $Dark
        New-ScheduledTaskTrigger -AtLogOn -User $user
        New-CimInstance -CimClass $unlockClass -ClientOnly -Property @{ StateChange = 8; UserId = $user }  # 8 = session unlock
    )
    $settings = New-ScheduledTaskSettingsSet -StartWhenAvailable -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries `
        -ExecutionTimeLimit (New-TimeSpan -Minutes 2) -MultipleInstances IgnoreNew
    $principal = New-ScheduledTaskPrincipal -UserId $user -LogonType Interactive -RunLevel Limited
    Register-ScheduledTask -TaskPath '\dotfiles\' -TaskName 'Theme auto' -Action $action -Trigger $triggers `
        -Settings $settings -Principal $principal -Force | Out-Null
    Write-Host "theme-schedule: light at $Light, dark at $Dark"
    # apply the right mode now (theme-auto.ps1 is written before run_after scripts run)
    if (Test-Path $script) { & $pwsh -NoProfile -File $script -Light $Light -Dark $Dark }
} catch {
    Write-Host "theme-schedule: failed: $_"
}
exit 0
