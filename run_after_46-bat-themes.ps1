# bat (and delta, which uses bat's themes): install the Rosé Pine themes; Catppuccin ships
# with bat. Runs on every apply but does nothing once both are present. Skips quietly when
# bat isn't on PATH yet (e.g. the apply that installed it): open a new shell and apply again.
if (-not (Get-Command bat -ErrorAction SilentlyContinue)) {
    Write-Host 'bat-themes: bat not found, skipping'
    exit 0
}
$themes = Join-Path (bat --config-dir) 'themes'
$added = $false
foreach ($t in 'rose-pine', 'rose-pine-dawn') {
    # bat names a theme after its file name, so this is BAT_THEME=rose-pine / rose-pine-dawn
    if (Test-Path "$themes\$t.tmTheme") { continue }
    Write-Host "bat-themes: installing $t"
    try {
        New-Item -ItemType Directory -Force $themes | Out-Null
        Invoke-WebRequest -UseBasicParsing -OutFile "$themes\$t.tmTheme" `
            "https://raw.githubusercontent.com/rose-pine/tm-theme/main/dist/$t.tmTheme"
        $added = $true
    } catch {
        Write-Host "bat-themes: $t failed: $_"
    }
}
# Rebuild after a download, and also when bat doesn't list them (its cache is dropped when a
# bat upgrade makes it incompatible).
if ($added -or -not (bat --list-themes 2>$null | Select-String -SimpleMatch 'rose-pine-dawn' -Quiet)) {
    bat cache --build | Out-Null
}
exit 0
