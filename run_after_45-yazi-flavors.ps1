# yazi: install the Catppuccin flavors theme-sync switches between (yazi-rs/flavors).
# Runs on every apply but does nothing once both are present. Skips quietly when yazi
# isn't on PATH yet (e.g. the apply that installed it): open a new shell and apply again.
$flavors = "$env:APPDATA\yazi\config\flavors"
if (-not (Get-Command ya -ErrorAction SilentlyContinue)) {
    Write-Host 'yazi-flavors: ya not found, skipping'
    exit 0
}
foreach ($f in 'catppuccin-mocha', 'catppuccin-latte') {
    if (Test-Path "$flavors\$f.yazi") { continue }
    Write-Host "yazi-flavors: installing $f"
    ya pkg add "yazi-rs/flavors:$f"
}
exit 0
