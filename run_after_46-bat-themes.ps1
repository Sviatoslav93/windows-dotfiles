# bat (and delta, which uses bat's themes): install the Rosé Pine, Kanagawa and Vesper themes;
# Catppuccin ships with bat. Runs on every apply but does nothing once all are present. Skips quietly when
# bat isn't on PATH yet (e.g. the apply that installed it): open a new shell and apply again.
if (-not (Get-Command bat -ErrorAction SilentlyContinue)) {
    Write-Host 'bat-themes: bat not found, skipping'
    exit 0
}
$themes = Join-Path (bat --config-dir) 'themes'
$added = $false
# bat names a theme after its file name, so these are BAT_THEME=rose-pine, kanagawa, ...
# (Kanagawa Lotus has no tmTheme of its own: it comes from the kanagawa-lotus yazi flavor.)
$urls = [ordered]@{
    'rose-pine'      = 'https://raw.githubusercontent.com/rose-pine/tm-theme/main/dist/rose-pine.tmTheme'
    'rose-pine-dawn' = 'https://raw.githubusercontent.com/rose-pine/tm-theme/main/dist/rose-pine-dawn.tmTheme'
    'kanagawa'       = 'https://raw.githubusercontent.com/rebelot/kanagawa.nvim/master/extras/tmTheme/kanagawa.tmTheme'
    'kanagawa-lotus' = 'https://raw.githubusercontent.com/muratoffalex/kanagawa-lotus.yazi/main/tmtheme.xml'
    'vesper'         = 'https://raw.githubusercontent.com/adriandlam/vesper-bat/main/Vesper.tmTheme'
}
foreach ($t in $urls.Keys) {
    if (Test-Path "$themes\$t.tmTheme") { continue }
    Write-Host "bat-themes: installing $t"
    try {
        New-Item -ItemType Directory -Force $themes | Out-Null
        Invoke-WebRequest -UseBasicParsing -OutFile "$themes\$t.tmTheme" $urls[$t]
        $added = $true
    } catch {
        Write-Host "bat-themes: $t failed: $_"
    }
}
# Rebuild after a download, and also when bat doesn't list them (its cache is dropped when a
# bat upgrade makes it incompatible).
if ($added -or -not (bat --list-themes 2>$null | Select-String -SimpleMatch 'vesper' -Quiet)) {
    bat cache --build | Out-Null
}
exit 0
