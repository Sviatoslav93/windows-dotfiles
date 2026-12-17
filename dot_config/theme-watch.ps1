# theme-watch: re-sync the themed apps whenever the Windows app mode changes (Settings,
# PowerToys Light Switch, ...). Runs for the whole session, started at logon by the scheduled
# task "\dotfiles\Theme watch" (registered by run_onchange_after_55-theme-watch.ps1).
# This only follows the mode; nothing here changes it.

if (-not ('DotfilesTheme.Watch' -as [type])) {
    Add-Type -Namespace DotfilesTheme -Name Watch -MemberDefinition @'
[DllImport("advapi32.dll")]
public static extern int RegNotifyChangeKeyValue(Microsoft.Win32.SafeHandles.SafeRegistryHandle hKey,
    bool bWatchSubtree, uint dwNotifyFilter, IntPtr hEvent, bool fAsynchronous);
'@
}

$sync = Join-Path $PSScriptRoot 'theme-sync.ps1'
$path = 'Software\Microsoft\Windows\CurrentVersion\Themes\Personalize'
$key = [Microsoft.Win32.Registry]::CurrentUser.OpenSubKey($path)
if (-not $key) { exit 0 }

function Get-Mode { $key.GetValue('AppsUseLightTheme', 0) }

# catch up on a switch made while this wasn't running (before logon, after a crash)
& $sync | Out-Null
$last = Get-Mode

while ($true) {
    # blocks until a value under the key is written (REG_NOTIFY_CHANGE_LAST_SET = 4)
    if ([DotfilesTheme.Watch]::RegNotifyChangeKeyValue($key.Handle, $false, 4, [IntPtr]::Zero, $false) -ne 0) {
        Start-Sleep -Seconds 5; continue
    }
    Start-Sleep -Milliseconds 500   # let the writer finish (apps and system mode are set together)
    $mode = Get-Mode
    if ($mode -ne $last) {
        $last = $mode
        try { & $sync | Out-Null } catch { }
    }
}
