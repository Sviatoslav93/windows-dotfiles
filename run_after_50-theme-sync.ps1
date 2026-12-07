# Apply the current theme in the variant matching the Windows app mode (see ~/.config/theme-sync.ps1).
# Runs on every apply so freshly written theme-dark/theme-light files reach the live copies.
$script = Join-Path $HOME '.config\theme-sync.ps1'
if (Test-Path $script) {
    $mode = & $script
    Write-Host "theme-sync: $mode"
}
exit 0
