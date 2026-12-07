# yazi: install the flavors theme-sync switches between. Runs on every apply but does
# nothing once all are present.
#   Catppuccin: yazi-rs/flavors via `ya pkg` (skipped quietly when yazi isn't on PATH yet,
#               e.g. the apply that installed it: open a new shell and apply again).
#   Rosé Pine : rose-pine/yazi keeps its flavors in a subfolder `ya pkg` can't address, so
#               the two files of each are downloaded directly.
$flavors = "$env:APPDATA\yazi\config\flavors"

foreach ($f in 'rose-pine', 'rose-pine-dawn') {
    $dir = "$flavors\$f.yazi"
    if (Test-Path "$dir\flavor.toml") { continue }
    Write-Host "yazi-flavors: installing $f"
    try {
        New-Item -ItemType Directory -Force $dir | Out-Null
        foreach ($file in 'flavor.toml', 'tmtheme.xml') {
            Invoke-WebRequest -UseBasicParsing -OutFile "$dir\$file" `
                "https://raw.githubusercontent.com/rose-pine/yazi/main/flavors/$f.yazi/$file"
        }
    } catch {
        Write-Host "yazi-flavors: $f failed: $_"
        Remove-Item -Recurse -Force $dir -ErrorAction SilentlyContinue
    }
}

if (-not (Get-Command ya -ErrorAction SilentlyContinue)) {
    Write-Host 'yazi-flavors: ya not found, skipping catppuccin'
    exit 0
}
foreach ($f in 'catppuccin-mocha', 'catppuccin-latte') {
    if (Test-Path "$flavors\$f.yazi") { continue }
    Write-Host "yazi-flavors: installing $f"
    ya pkg add "yazi-rs/flavors:$f"
}
exit 0
