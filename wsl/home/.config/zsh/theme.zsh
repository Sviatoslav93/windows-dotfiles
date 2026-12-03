# Catppuccin Mocha (dark) / Latte (light), following the Windows app mode.
# Mirrors ~/.config/theme-sync.ps1 on the Windows side: copies the matching variant into
# the files lazygit, delta, yazi and starship read. Windows Terminal, zellij and nvim follow
# the terminal on their own.

THEME_MODE=dark
if (( $+commands[reg.exe] )) &&
   reg.exe query 'HKCU\Software\Microsoft\Windows\CurrentVersion\Themes\Personalize' \
       /v AppsUseLightTheme 2>/dev/null | grep -q '0x1'; then
    THEME_MODE=light
fi

() {
    local mode=$1 flavour=Mocha lg=$HOME/.config/lazygit
    [[ $mode == light ]] && flavour=Latte

    # write only when the content changes
    write() { [[ -f $1 && "$(<$1)" == "$2" ]] || { mkdir -p "${1:h}" && print -r -- "$2" > "$1" } }

    # bat; the themes are installed by setup.sh (delta uses them too, via the features below)
    export BAT_THEME="Catppuccin $flavour"

    # lazygit: base config + theme.yml
    local src="$lg/theme-$mode.yml"
    [[ -f $src ]] && write "$lg/theme.yml" "$(<$src)"
    export LG_CONFIG_FILE="$lg/config.yml,$lg/theme.yml"

    # delta (git pager): git config includes ~/.config/git/theme, which picks a flavour
    # from ~/.config/delta/catppuccin.gitconfig (the catppuccin/delta port)
    write "$HOME/.config/git/theme" "[delta]
	features = catppuccin-${flavour:l}"

    # yazi: flavors are installed by setup.sh; dark and light get the same one so yazi
    # doesn't rely on detecting the terminal background
    write "$HOME/.config/yazi/theme.toml" "[flavor]
dark = \"catppuccin-${flavour:l}\"
light = \"catppuccin-${flavour:l}\""

    # starship has no dark/light switch: render a copy with the matching palette
    if [[ -f $HOME/.config/starship.toml ]]; then
        write "$HOME/.cache/starship/starship.toml" \
            "$(sed "s/^palette = .*/palette = 'catppuccin_${flavour:l}'/" $HOME/.config/starship.toml)"
        export STARSHIP_CONFIG=$HOME/.cache/starship/starship.toml
    fi

    unfunction write
} $THEME_MODE
