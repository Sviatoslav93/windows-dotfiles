# $PROFILE lives under the Documents folder, which OneDrive (and localized Windows) can move,
# so chezmoi can't target it by a fixed path. The real profile is ~/.config/powershell/;
# this writes a one-line stub at the real $PROFILE location that dot-sources it.
$docs = [Environment]::GetFolderPath('MyDocuments')
if (-not $docs) { Write-Warning 'pwsh-profile: no Documents folder'; exit 0 }
$dir  = Join-Path $docs 'PowerShell'
$path = Join-Path $dir 'Microsoft.PowerShell_profile.ps1'
$stub = @'
# Managed by chezmoi (windows-dotfiles): the real profile is ~/.config/powershell/.
. "$HOME\.config\powershell\Microsoft.PowerShell_profile.ps1"
'@

if (Test-Path -LiteralPath $path) {
    $current = Get-Content -LiteralPath $path -Raw
    if ($current -eq $stub) { exit 0 }
    # Keep whatever was there (an old hand-written profile) instead of overwriting it.
    $bak = "$path.bak"
    if (Test-Path -LiteralPath $bak) { $bak = "$path.$(Get-Date -Format yyyyMMdd-HHmmss).bak" }
    Move-Item -LiteralPath $path -Destination $bak
    Write-Host "pwsh-profile: moved old profile to $bak"
}
New-Item -ItemType Directory -Force -Path $dir | Out-Null
Set-Content -LiteralPath $path -Value $stub -NoNewline
Write-Host "pwsh-profile: $path -> ~/.config/powershell/"
