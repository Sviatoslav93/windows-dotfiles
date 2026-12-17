# Mouse cursors: Bibata Modern from ful1e5/Bibata_Cursor, Classic (black, white outline) and
# Ice (white, black outline). Installed per user into %LOCALAPPDATA%\Cursors\<name> (no admin;
# the release's install.inf copies into C:\Windows). theme-sync picks the scheme by the Windows
# mode: Classic in light mode, Ice in dark mode, so the pointer always contrasts with the page.
# chezmoi re-runs this whenever the file changes: bump $Version or switch $Size here.
# Undo: Settings > Bluetooth & devices > Mouse > Additional mouse settings > Pointers > Windows Default.
$Version = 'v2.0.7'
$Size = 'Regular'   # or Large / Extra-Large
$Sets = 'Bibata-Modern-Classic', 'Bibata-Modern-Ice'

$tmp = Join-Path ([IO.Path]::GetTempPath()) "dotfiles-cursors-$PID"
try {
    foreach ($set in $Sets) {
        Write-Host "cursors: installing $set $Version ($Size)"
        New-Item -ItemType Directory -Force "$tmp\$set" | Out-Null
        Invoke-WebRequest -UseBasicParsing -OutFile "$tmp\$set.zip" `
            "https://github.com/ful1e5/Bibata_Cursor/releases/download/$Version/$set-Windows.zip"
        Expand-Archive "$tmp\$set.zip" "$tmp\$set" -Force
        $src = Join-Path "$tmp\$set" "$set-$Size-Windows"
        if (-not (Test-Path "$src\Pointer.cur")) { throw "$set-$Size-Windows not found in the zip" }
        $dir = Join-Path $env:LOCALAPPDATA "Cursors\$set"
        New-Item -ItemType Directory -Force $dir | Out-Null
        Copy-Item "$src\*.cur", "$src\*.ani" $dir -Force
    }
} catch {
    Write-Host "cursors: failed: $_"
    exit 0
} finally {
    Remove-Item $tmp -Recurse -Force -ErrorAction SilentlyContinue
}

# theme-sync (run_after_50, later in this apply) sets the scheme; it rewrites it only when the
# scheme name differs, so clear the name to make it reload the new files.
Remove-ItemProperty 'HKCU:\Control Panel\Cursors' -Name '(default)' -ErrorAction SilentlyContinue
exit 0
