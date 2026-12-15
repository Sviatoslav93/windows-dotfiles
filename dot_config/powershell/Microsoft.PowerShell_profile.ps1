# PowerShell 7 profile (managed by chezmoi: edit in the chezmoi source dir (`chezmoi cd`), then `chezmoi apply`)

function Test-Cmd([string]$Name) { [bool](Get-Command $Name -ErrorAction SilentlyContinue) }

# --- Environment -------------------------------------------------------------
$env:EDITOR = 'nvim'
$env:VISUAL = 'nvim'
$env:LESS = '-R'
# Theme (catppuccin | rose-pine | github | kanagawa | vesper) in the variant matching the Windows app mode: theme-sync
# writes the files every themed app reads and sets BAT_THEME / DOTFILES_THEME.
# Switch with `theme dark|light|toggle` or `theme catppuccin|rose-pine|github|kanagawa|vesper`; `theme` prints the current one.
if (Test-Path "$HOME\.config\theme-sync.ps1") { $null = & "$HOME\.config\theme-sync.ps1" }
function theme { & "$HOME\.config\theme-set.ps1" @args }
$env:LG_CONFIG_FILE = "$env:LOCALAPPDATA\lazygit\config.yml,$env:LOCALAPPDATA\lazygit\theme.yml"
if (Test-Path "$HOME\.cache\starship\starship.toml") { $env:STARSHIP_CONFIG = "$HOME\.cache\starship\starship.toml" }
[Console]::OutputEncoding = [System.Text.Encoding]::UTF8

# --- PSReadLine --------------------------------------------------------------
Set-PSReadLineOption -EditMode Emacs -HistoryNoDuplicates -MaximumHistoryCount 100000 -BellStyle None
# Predictions need a real terminal; skip them when output is redirected (scripts, CI, agents).
if (-not [Console]::IsOutputRedirected) {
    Set-PSReadLineOption -PredictionSource History -PredictionViewStyle ListView
}
Set-PSReadLineKeyHandler -Key Tab -Function MenuComplete
Set-PSReadLineKeyHandler -Key UpArrow -Function HistorySearchBackward
Set-PSReadLineKeyHandler -Key DownArrow -Function HistorySearchForward

# --- Navigation --------------------------------------------------------------
function .. { Set-Location .. }
function ... { Set-Location ../.. }
function mkcd([string]$Path) { New-Item -ItemType Directory -Force $Path | Out-Null; Set-Location $Path }

# --- Git (replace built-in gc/gp/gl aliases) ---------------------------------
foreach ($a in 'gc', 'gp', 'gl') { Remove-Item "Alias:$a" -Force -ErrorAction SilentlyContinue }
function gs { git status @args }
function ga { git add @args }
function gc { git commit @args }
function gp { git push @args }
function gl { git pull @args }

# --- ls (eza) ----------------------------------------------------------------
if (Test-Cmd eza) {
    function ll { eza -lh --git --icons @args }
    function la { eza -lah --git --icons @args }
    function lt { eza --tree --level=2 --icons @args }
    function l { eza -1 --icons @args }
} else {
    function ll { Get-ChildItem @args }
    function la { Get-ChildItem -Force @args }
}

# --- cat (bat) ---------------------------------------------------------------
if (Test-Cmd bat) {
    Remove-Item Alias:cat -Force -ErrorAction SilentlyContinue
    function cat { bat @args }
    function catp { bat --plain @args }
}

# --- Misc --------------------------------------------------------------------
function reload { . $PROFILE }

function extract([string]$File) {
    if (-not (Test-Path $File -PathType Leaf)) { Write-Error "extract: '$File' is not a file"; return }
    switch -Regex ($File) {
        '\.(tar|tar\..+|tgz|tbz2|txz|zip)$' { tar -xf $File; break }
        '\.(7z|rar|gz|bz2|xz)$' { 7z x $File; break }
        default { Write-Error "extract: unknown archive format: $File" }
    }
}

# --- Tools -------------------------------------------------------------------
# fzf: Ctrl+T files, Ctrl+R history
try {
    Import-Module PSFzf -ErrorAction Stop
    Set-PsFzfOption -PSReadlineChordProvider 'Ctrl+t' -PSReadlineChordReverseHistory 'Ctrl+r'
} catch {}

if (Test-Cmd starship) { Invoke-Expression (& starship init powershell | Out-String) }
if (Test-Cmd zoxide) { Invoke-Expression (& { (zoxide init powershell | Out-String) }) }

# yazi: `y` opens it and cds to the directory you quit from (q; Q quits without cd).
# yazi needs `file` for mime types; Git for Windows ships one.
$gitFile = 'C:\Program Files\Git\usr\bin\file.exe'
if (Test-Path $gitFile) { $env:YAZI_FILE_ONE = $gitFile }
function y {
    $tmp = (New-TemporaryFile).FullName
    yazi @args --cwd-file="$tmp"
    $cwd = Get-Content -Path $tmp -Encoding UTF8
    if (-not [String]::IsNullOrEmpty($cwd) -and $cwd -ne $PWD.Path) {
        Set-Location -LiteralPath (Resolve-Path -LiteralPath $cwd).Path
    }
    Remove-Item -Path $tmp
}
