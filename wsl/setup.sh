#!/usr/bin/env bash
# Set up WSL Ubuntu with the configs in wsl/home. Safe to re-run.
# From Windows:  wsl -d Ubuntu -- bash /mnt/d/windows-dotfiles/wsl/setup.sh
set -euo pipefail

here="$(cd "$(dirname "$0")" && pwd)"
arch="$(uname -m)"   # x86_64 or aarch64
bin="$HOME/.local/bin"
mkdir -p "$bin"

echo '==> apt packages'
sudo apt-get update -q
sudo apt-get install -y -q \
  zsh git curl unzip file build-essential \
  fzf ripgrep fd-find bat eza zoxide git-delta

# Ubuntu names these batcat / fdfind
[ -e "$bin/bat" ] || ln -s "$(command -v batcat)" "$bin/bat"
[ -e "$bin/fd" ]  || ln -s "$(command -v fdfind)" "$bin/fd"

# Install a binary from a GitHub release tarball into ~/.local/bin
gh_release() { # <name> <url> <path inside tarball>
  command -v "$1" >/dev/null && return
  echo "==> $1"
  local tmp; tmp="$(mktemp -d)"
  curl -fsSL "$2" | tar xz -C "$tmp"
  install "$tmp/$3" "$bin/$1"
  rm -rf "$tmp"
}

# Neovim 0.11+ (the config uses vim.lsp.config; apt's version is too old)
if ! command -v nvim >/dev/null; then
  echo '==> neovim'
  rm -rf "$HOME/.local/nvim"
  mkdir -p "$HOME/.local/nvim"
  curl -fsSL "https://github.com/neovim/neovim/releases/latest/download/nvim-linux-${arch/aarch64/arm64}.tar.gz" \
    | tar xz -C "$HOME/.local/nvim" --strip-components=1
  ln -sf "$HOME/.local/nvim/bin/nvim" "$bin/nvim"
fi

lg_ver="$(curl -fsSL https://api.github.com/repos/jesseduffield/lazygit/releases/latest | grep -Po '"tag_name": *"v\K[^"]*')"
gh_release lazygit \
  "https://github.com/jesseduffield/lazygit/releases/download/v${lg_ver}/lazygit_${lg_ver}_Linux_${arch/aarch64/arm64}.tar.gz" lazygit
gh_release zellij \
  "https://github.com/zellij-org/zellij/releases/latest/download/zellij-${arch}-unknown-linux-musl.tar.gz" zellij

# yazi + ya (released as a zip, so not via gh_release)
if ! command -v yazi >/dev/null; then
  echo '==> yazi'
  tmp="$(mktemp -d)"
  curl -fsSL -o "$tmp/yazi.zip" \
    "https://github.com/sxyazi/yazi/releases/latest/download/yazi-${arch}-unknown-linux-musl.zip"
  unzip -q "$tmp/yazi.zip" -d "$tmp"
  install "$tmp/yazi-${arch}-unknown-linux-musl/yazi" "$tmp/yazi-${arch}-unknown-linux-musl/ya" "$bin/"
  rm -rf "$tmp"
fi

if ! command -v starship >/dev/null; then
  echo '==> starship'
  curl -fsSL https://starship.rs/install.sh | sh -s -- -y -b "$bin"
fi

# zsh plugin manager (used by ~/.config/zsh/zz-plugins.zsh)
[ -d "$HOME/.local/share/antidote" ] || \
  git clone -q --depth=1 https://github.com/mattmc3/antidote.git "$HOME/.local/share/antidote"

echo '==> configs'
cp -r "$here/home/." "$HOME/"

# Catppuccin and Rosé Pine themes for bat and delta (apt's bat/delta don't bundle them;
# delta reads bat's cache). bat names a theme after its file.
themes="$HOME/.config/bat/themes"
rebuild=
mkdir -p "$themes"
for f in Mocha Latte; do
  [ -f "$themes/Catppuccin $f.tmTheme" ] && continue
  echo "==> bat theme Catppuccin $f"
  curl -fsSL -o "$themes/Catppuccin $f.tmTheme" \
    "https://raw.githubusercontent.com/catppuccin/bat/main/themes/Catppuccin%20$f.tmTheme"
  rebuild=1
done
for f in rose-pine rose-pine-dawn; do
  [ -f "$themes/$f.tmTheme" ] && continue
  echo "==> bat theme $f"
  curl -fsSL -o "$themes/$f.tmTheme" \
    "https://raw.githubusercontent.com/rose-pine/tm-theme/main/dist/$f.tmTheme"
  rebuild=1
done
# Kanagawa Wave from kanagawa.nvim; Lotus has no tmTheme of its own, so it comes from the
# kanagawa-lotus yazi flavor
for f in kanagawa=https://raw.githubusercontent.com/rebelot/kanagawa.nvim/master/extras/tmTheme/kanagawa.tmTheme \
         kanagawa-lotus=https://raw.githubusercontent.com/muratoffalex/kanagawa-lotus.yazi/main/tmtheme.xml \
         vesper=https://raw.githubusercontent.com/adriandlam/vesper-bat/main/Vesper.tmTheme; do
  [ -f "$themes/${f%%=*}.tmTheme" ] && continue
  echo "==> bat theme ${f%%=*}"
  curl -fsSL -o "$themes/${f%%=*}.tmTheme" "${f#*=}"
  rebuild=1
done
[ -n "$rebuild" ] && bat cache --build >/dev/null

# Flavors for yazi; theme.zsh points ~/.config/yazi/theme.toml at one of them
for f in catppuccin-mocha=yazi-rs/flavors:catppuccin-mocha catppuccin-latte=yazi-rs/flavors:catppuccin-latte \
         kanagawa=dangooddd/kanagawa kanagawa-lotus=muratoffalex/kanagawa-lotus; do
  if [ ! -d "$HOME/.config/yazi/flavors/${f%%=*}.yazi" ]; then
    echo "==> yazi flavor ${f%%=*}"
    "$bin/ya" pkg add "${f#*=}"
  fi
done
# rose-pine/yazi keeps its flavors in a subfolder `ya pkg` can't address: download directly
for f in rose-pine rose-pine-dawn; do
  dir="$HOME/.config/yazi/flavors/$f.yazi"
  [ -f "$dir/flavor.toml" ] && continue
  echo "==> yazi flavor $f"
  mkdir -p "$dir"
  for file in flavor.toml tmtheme.xml; do
    curl -fsSL -o "$dir/$file" \
      "https://raw.githubusercontent.com/rose-pine/yazi/main/flavors/$f.yazi/$file"
  done
done

# Git commit signing, only when an SSH key exists in WSL
if [ -f "$HOME/.ssh/id_ed25519.pub" ]; then
  printf '[user]\n\tsigningkey = ~/.ssh/id_ed25519.pub\n[gpg]\n\tformat = ssh\n[commit]\n\tgpgsign = true\n[tag]\n\tgpgsign = true\n' \
    > "$HOME/.config/git/signing"
else
  rm -f "$HOME/.config/git/signing"
  echo '    (no ~/.ssh/id_ed25519.pub: commit signing off)'
fi

if [ "$(getent passwd "$USER" | cut -d: -f7)" != "$(command -v zsh)" ]; then
  echo '==> default shell: zsh'
  sudo chsh -s "$(command -v zsh)" "$USER"
fi

echo 'Done. Open a new Ubuntu tab to start zsh.'
