#!/usr/bin/env bash
# Bootstrap a new box: install Oh My Zsh + zim, then symlink dotfiles into $HOME.
# Safe to re-run. Existing files are moved to <file>.backup.<timestamp>.
#
# Degrades gracefully on restricted networks (e.g. Coder workspaces that can't
# reach package repos or GitHub): steps that can't download are skipped with a
# warning instead of failing the whole install.
set -euo pipefail

DOTFILES="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
STAMP="$(date +%Y%m%d%H%M%S)"
CURL=(curl -fsSL --connect-timeout 10 --max-time 120)
WARNINGS=()

warn() {
  echo "warning  $*" >&2
  WARNINGS+=("$*")
}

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

# Append a line to a file once, tagged so re-runs don't duplicate it.
append_once() {
  local file="$1" marker="$2" line="$3"
  grep -qF "$marker" "$file" 2>/dev/null && return
  printf '\n# %s\n%s\n' "$marker" "$line" >> "$file"
  echo "append   $file: $line"
}

can_root() {
  [[ "$(id -u)" -eq 0 ]] || { command -v sudo >/dev/null && sudo -n true 2>/dev/null; }
}

# Run as root directly, otherwise via passwordless sudo.
as_root() {
  if [[ "$(id -u)" -eq 0 ]]; then "$@"; else sudo -n "$@"; fi
}

install_packages() {
  if command -v brew >/dev/null; then brew install "$@"; return; fi
  if ! can_root; then
    warn "can't install $* (need root or passwordless sudo)"
    return 1
  fi
  if command -v apt-get >/dev/null; then
    as_root env DEBIAN_FRONTEND=noninteractive apt-get update -qq || true
    as_root env DEBIAN_FRONTEND=noninteractive apt-get install -y -qq "$@"
  elif command -v dnf >/dev/null; then as_root dnf install -y -q "$@"
  elif command -v yum >/dev/null; then as_root yum install -y -q "$@"
  elif command -v apk >/dev/null; then as_root apk add --no-cache "$@"
  elif command -v pacman >/dev/null; then as_root pacman -Sy --noconfirm "$@"
  else
    warn "can't install $* (no supported package manager)"
    return 1
  fi || {
    warn "package install failed for $* (package repos unreachable?)"
    return 1
  }
}

finish() {
  echo
  if (( ${#WARNINGS[@]} )); then
    echo "Finished with warnings:"
    printf '  - %s\n' "${WARNINGS[@]}"
  else
    echo "Done."
  fi
  echo "Put machine-specific config in ~/.zshrc.local, then open a new shell."
  exit 0
}

# Vi mode for bash too, so it's there even if zsh can't be set up.
append_once "$HOME/.bashrc" "Added by dotfiles: vi mode" "set -o vi"

missing=()
for pkg in git curl; do
  command -v "$pkg" >/dev/null || missing+=("$pkg")
done
if (( ${#missing[@]} )); then
  echo "Installing ${missing[*]}..."
  install_packages "${missing[@]}" || true
fi

# zsh comes from zsh-bin (https://github.com/romkatv/zsh-bin), a static build
# installed into ~/.local. Flags keep the installer from prompting.
export PATH="$HOME/.local/bin:$PATH"
if ! command -v zsh >/dev/null; then
  echo "Installing zsh (zsh-bin) into ~/.local..."
  sh -c "$(curl -fsSL https://raw.githubusercontent.com/romkatv/zsh-bin/master/install)" \
    -- -q -d "$HOME/.local" -e no </dev/null ||
    warn "zsh-bin install failed (github.com unreachable?)"
fi

if ! command -v zsh >/dev/null; then
  warn "zsh unavailable; only bash vi mode was configured."
  finish
fi

link "$DOTFILES/zsh/.zshrc" "$HOME/.zshrc"
link "$DOTFILES/zsh/.zimrc" "$HOME/.zimrc"

if ! command -v git >/dev/null || ! command -v curl >/dev/null; then
  warn "git/curl unavailable; skipped Oh My Zsh and zim downloads"
else
  if [[ ! -d "$HOME/.oh-my-zsh" ]]; then
    echo "Installing Oh My Zsh..."
    if omz_installer="$("${CURL[@]}" https://raw.githubusercontent.com/ohmyzsh/ohmyzsh/master/tools/install.sh)"; then
      RUNZSH=no CHSH=no KEEP_ZSHRC=yes sh -c "$omz_installer" ||
        warn "Oh My Zsh install failed (github.com unreachable?)"
    else
      warn "couldn't download the Oh My Zsh installer (raw.githubusercontent.com unreachable?)"
    fi
  fi

  # Install zim modules from ~/.zimrc. Runs in a plain zsh (no ~/.zshrc)
  # because zimfw copies the caller's options into its workers, and vi mode
  # can't be set there without a terminal.
  export ZIM_HOME="$HOME/.zim"
  if [[ ! -e "$ZIM_HOME/zimfw.zsh" ]]; then
    "${CURL[@]}" --create-dirs -o "$ZIM_HOME/zimfw.zsh" \
      https://github.com/zimfw/zimfw/releases/latest/download/zimfw.zsh ||
      warn "couldn't download zimfw (github.com unreachable?)"
  fi
  if [[ -e "$ZIM_HOME/zimfw.zsh" ]]; then
    zsh -c 'source "$ZIM_HOME/zimfw.zsh" install -q' ||
      warn "zim module install failed (github.com unreachable?)"
  fi
fi

# Make zsh the login shell. In containers (e.g. Coder workspaces) chsh may be
# unavailable, so fall back to handing off from bash.
ZSH_BIN="$(command -v zsh)"
if [[ "$(basename "${SHELL:-}")" != "zsh" ]]; then
  if can_root && as_root chsh -s "$ZSH_BIN" "$(id -un)" 2>/dev/null; then
    echo "login shell set to $ZSH_BIN"
  else
    # Absolute path: ~/.local/bin may not be on bash's PATH.
    append_once "$HOME/.bashrc" "Added by dotfiles: hand interactive bash sessions to zsh" \
      "[[ \$- == *i* && -x $ZSH_BIN ]] && exec $ZSH_BIN -l"
  fi
fi

finish
