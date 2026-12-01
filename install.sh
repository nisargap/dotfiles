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

command -v zsh >/dev/null || { echo "zsh is not installed" >&2; exit 1; }

if [[ ! -d "$HOME/.oh-my-zsh" ]]; then
  echo "Installing Oh My Zsh..."
  RUNZSH=no CHSH=no KEEP_ZSHRC=yes sh -c \
    "$(curl -fsSL https://raw.githubusercontent.com/ohmyzsh/ohmyzsh/master/tools/install.sh)"
fi

link "$DOTFILES/zsh/.zshrc" "$HOME/.zshrc"
link "$DOTFILES/zsh/.zimrc" "$HOME/.zimrc"

# Downloads zimfw.zsh on first run and installs modules from ~/.zimrc.
zsh -ic 'zimfw install -q' || true

if [[ "$(basename "${SHELL:-}")" != "zsh" ]]; then
  echo "Tip: make zsh your login shell with: chsh -s \"$(command -v zsh)\""
fi
echo "Done. Put machine-specific config in ~/.zshrc.local, then open a new shell."
