# Theme (catppuccin | rose-pine | github | kanagawa | vesper) in the dark/light variant matching the Windows app mode.
# Mirrors ~/.config/theme-sync.ps1 on the Windows side and reads the same state from the
# Windows registry (via reg.exe), so both sides always match:
#   mode : HKCU\...\Themes\Personalize\AppsUseLightTheme
#   theme: HKCU\Software\dotfiles\Theme   (missing = catppuccin)
# Writes the files lazygit, delta, yazi, zellij and starship read, and exports BAT_THEME
# and DOTFILES_THEME (nvim). Windows Terminal follows Windows on its own.
#
# `theme catppuccin|rose-pine|github|kanagawa|vesper` changes it (on Windows too); `theme` prints
# the current one. The mode is switched in Windows (PowerToys Light Switch); open shells pick
# it up with `theme`.

_theme_sync() {
    local mode=dark theme=catppuccin
    if (( $+commands[reg.exe] )); then
        reg.exe query 'HKCU\Software\Microsoft\Windows\CurrentVersion\Themes\Personalize' \
            /v AppsUseLightTheme 2>/dev/null | grep -q '0x1' && mode=light
        # "    Theme    REG_SZ    rose-pine\r" -> rose-pine
        local out=$(reg.exe query 'HKCU\Software\dotfiles' /v Theme 2>/dev/null)
        local line=${(M)${(f)out}:#*REG_SZ*}
        local t=${${line##* }%$'\r'}
        [[ $t == (catppuccin|rose-pine|github|kanagawa|vesper) ]] && theme=$t
    fi

    # Names each app uses for the variant: bat, delta feature, yazi flavor, starship palette
    local bat delta yazi palette
    case $theme-$mode in
        catppuccin-dark)  bat='Catppuccin Mocha' delta=catppuccin-mocha yazi=catppuccin-mocha palette=catppuccin_mocha ;;
        catppuccin-light) bat='Catppuccin Latte' delta=catppuccin-latte yazi=catppuccin-latte palette=catppuccin_latte ;;
        rose-pine-dark)   bat=rose-pine       delta=rose-pine      yazi=rose-pine      palette=rose_pine_main ;;
        rose-pine-light)  bat=rose-pine-dawn  delta=rose-pine-dawn yazi=rose-pine-dawn palette=rose_pine_dawn ;;
        # GitHub: bat has no GitHub dark, so dark syntax uses Visual Studio Dark+; no yazi
        # flavor exists, so yazi keeps its built-in colours ('')
        github-dark)      bat='Visual Studio Dark+' delta=github-dark yazi= palette=github_dark ;;
        github-light)     bat=GitHub          delta=github-light   yazi=               palette=github_light ;;
        kanagawa-dark)    bat=kanagawa        delta=kanagawa-wave  yazi=kanagawa       palette=kanagawa_wave ;;
        kanagawa-light)   bat=kanagawa-lotus  delta=kanagawa-lotus yazi=kanagawa-lotus palette=kanagawa_lotus ;;
        # Vesper is dark-only: light mode is GitHub Light; no yazi flavor exists
        vesper-dark)      bat=vesper          delta=vesper         yazi=               palette=vesper ;;
        vesper-light)     bat=GitHub          delta=github-light   yazi=               palette=github_light ;;
    esac

    # write only when the content changes
    write() { [[ -f $1 && "$(<$1)" == "$2" ]] || { mkdir -p "${1:h}" && print -r -- "$2" > "$1" } }

    # bat; the Rosé Pine, Kanagawa and Vesper themes are installed by setup.sh (delta uses them too, see below)
    export BAT_THEME=$bat DOTFILES_THEME=$theme

    # lazygit: base config + theme.yml
    local lg=$HOME/.config/lazygit
    [[ -f $lg/themes/$theme-$mode.yml ]] && write "$lg/theme.yml" "$(<$lg/themes/$theme-$mode.yml)"
    export LG_CONFIG_FILE="$lg/config.yml,$lg/theme.yml"

    # zellij: config.kdl names sync-dark/sync-light; write both under those names
    local zj=$HOME/.config/zellij m
    for m in dark light; do
        [[ -f $zj/themes-src/$theme-$m.kdl ]] &&
            write "$zj/themes/sync-$m.kdl" "$(sed '/^themes {/{n;s/^\( *\)[A-Za-z0-9_-]*/\1sync-'$m'/}' $zj/themes-src/$theme-$m.kdl)"
    done

    # delta (git pager): git config includes ~/.config/git/theme, which picks a feature from
    # ~/.config/delta/{catppuccin,rose-pine,github,kanagawa,vesper}.gitconfig and the bat theme for syntax
    write "$HOME/.config/git/theme" "[delta]
	features = $delta
	syntax-theme = $bat"

    # yazi: dark and light get the same flavor so yazi doesn't rely on detecting the
    # terminal background
    write "$HOME/.config/yazi/theme.toml" "[flavor]
dark = \"$yazi\"
light = \"$yazi\""

    # starship has no dark/light switch: render a copy with the matching palette
    if [[ -f $HOME/.config/starship.toml ]]; then
        write "$HOME/.cache/starship/starship.toml" \
            "$(sed "s/^palette = .*/palette = '$palette'/" $HOME/.config/starship.toml)"
        export STARSHIP_CONFIG=$HOME/.cache/starship/starship.toml
    fi

    unfunction write
    print -r -- "$theme $mode"
}

# Change the theme through the Windows helper (registry + Windows-side sync),
# then re-sync this shell.
theme() {
    if [[ -n $1 ]]; then
        local ps=${commands[pwsh.exe]:-${commands[powershell.exe]}}
        local home=${"$(cmd.exe /c 'echo %USERPROFILE%' 2>/dev/null)"%$'\r'}
        if [[ -z $ps || -z $home ]]; then
            print -u2 "theme: pwsh.exe / cmd.exe not reachable (Windows interop off?)"
            return 1
        fi
        (cd /mnt/c && $ps -NoProfile -File "$home\\.config\\theme-set.ps1" $1) >/dev/null || return
    fi
    _theme_sync
}

_theme_sync >/dev/null
