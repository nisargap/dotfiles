#!/usr/bin/env bash
# Bootstrap a new box: install Oh My Zsh + zim, then symlink dotfiles into $HOME.
# Safe to re-run. Existing files are moved to <file>.backup.<timestamp>.
set -euo pipefail

DOTFILES="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
STAMP="$(date +%Y%m%d%H%M%S)"

link() {
  local src="$1" dest="$2"
  if [[ -L "$dest" && "$(readlink "$dest")" == "$src" ]]; then
    echo "ok       $dest"
    return
  fi
  if [[ -e "$dest" || -L "$dest" ]]; then
    mv "$dest" "$dest.backup.$STAMP"
    echo "backup   $dest -> $dest.backup.$STAMP"
  fi
  ln -s "$src" "$dest"
  echo "link     $dest -> $src"
}

# Run as root directly, otherwise via sudo when it's available.
as_root() {
  if [[ "$(id -u)" -eq 0 ]]; then "$@"
  elif command -v sudo >/dev/null; then sudo -n "$@"
  else return 1
  fi
}

install_packages() {
  if command -v apt-get >/dev/null; then
    as_root env DEBIAN_FRONTEND=noninteractive apt-get update -qq &&
      as_root env DEBIAN_FRONTEND=noninteractive apt-get install -y -qq "$@"
  elif command -v dnf >/dev/null; then as_root dnf install -y -q "$@"
  elif command -v yum >/dev/null; then as_root yum install -y -q "$@"
  elif command -v apk >/dev/null; then as_root apk add --no-cache "$@"
  elif command -v pacman >/dev/null; then as_root pacman -Sy --noconfirm "$@"
  elif command -v brew >/dev/null; then brew install "$@"
  else return 1
  fi
}

missing=()
for pkg in zsh git curl; do
  command -v "$pkg" >/dev/null || missing+=("$pkg")
done
if (( ${#missing[@]} )); then
  echo "Installing ${missing[*]}..."
  install_packages "${missing[@]}" || {
    echo "Could not install ${missing[*]}: no supported package manager or no root/sudo" >&2
    exit 1
  }
fi

if [[ ! -d "$HOME/.oh-my-zsh" ]]; then
  echo "Installing Oh My Zsh..."
  RUNZSH=no CHSH=no KEEP_ZSHRC=yes sh -c \
    "$(curl -fsSL https://raw.githubusercontent.com/ohmyzsh/ohmyzsh/master/tools/install.sh)"
fi

link "$DOTFILES/zsh/.zshrc" "$HOME/.zshrc"
link "$DOTFILES/zsh/.zimrc" "$HOME/.zimrc"

# Install zim modules from ~/.zimrc. Runs in a plain zsh (no ~/.zshrc) because
# zimfw copies the caller's options into its workers, and vi mode can't be set
# there without a terminal.
export ZIM_HOME="$HOME/.zim"
if [[ ! -e "$ZIM_HOME/zimfw.zsh" ]]; then
  curl -fsSL --create-dirs -o "$ZIM_HOME/zimfw.zsh" \
    https://github.com/zimfw/zimfw/releases/latest/download/zimfw.zsh
fi
zsh -c 'source "$ZIM_HOME/zimfw.zsh" install -q'

# Make zsh the login shell. In containers (e.g. Coder workspaces) chsh may be
# unavailable, so fall back to handing off from bash.
ZSH_BIN="$(command -v zsh)"
if [[ "$(basename "${SHELL:-}")" != "zsh" ]]; then
  if as_root chsh -s "$ZSH_BIN" "$(id -un)" 2>/dev/null; then
    echo "login shell set to $ZSH_BIN"
  elif ! grep -q 'exec zsh' "$HOME/.bashrc" 2>/dev/null; then
    printf '\n# Added by dotfiles: hand interactive bash sessions to zsh.\n[[ $- == *i* ]] && command -v zsh >/dev/null && exec zsh -l\n' >> "$HOME/.bashrc"
    echo "chsh unavailable; added 'exec zsh' to ~/.bashrc"
  fi
fi
echo "Done. Put machine-specific config in ~/.zshrc.local, then open a new shell."
