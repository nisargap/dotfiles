# Portable zsh config: Oh My Zsh core + zim-managed theme/plugins + vi mode.
# Machine-specific settings (work PATHs, tokens, aliases) go in ~/.zshrc.local,
# which is never committed.

export PATH="$HOME/bin:$HOME/.local/bin:/usr/local/bin:$PATH"

# ---------------------------------------------------------------------------
# Powerlevel9k — these must be set before the theme loads (via zim below).
# ---------------------------------------------------------------------------
POWERLEVEL9K_MODE="nerdfont-complete"
POWERLEVEL9K_LEFT_PROMPT_ELEMENTS=(context dir vcs)
POWERLEVEL9K_RIGHT_PROMPT_ELEMENTS=(vi_mode status command_execution_time background_jobs time)
POWERLEVEL9K_PROMPT_ON_NEWLINE=true
POWERLEVEL9K_SHORTEN_DIR_LENGTH=3
POWERLEVEL9K_VI_INSERT_MODE_STRING="INSERT"
POWERLEVEL9K_VI_COMMAND_MODE_STRING="NORMAL"

# ---------------------------------------------------------------------------
# Oh My Zsh — provides lib defaults, completion, and OMZ plugins.
# The theme is left empty because zim loads powerlevel9k.
# ---------------------------------------------------------------------------
export ZSH="$HOME/.oh-my-zsh"
ZSH_THEME=""
zstyle ':omz:update' mode reminder
plugins=(git)

if [[ -f "$ZSH/oh-my-zsh.sh" ]]; then
  source "$ZSH/oh-my-zsh.sh"
else
  autoload -Uz compinit && compinit
fi

# ---------------------------------------------------------------------------
# Zim — theme and extra plugins, declared in ~/.zimrc.
# Skipped if zimfw couldn't be downloaded (e.g. GitHub is unreachable).
# ---------------------------------------------------------------------------
ZIM_HOME="$HOME/.zim"
if [[ ! -e "$ZIM_HOME/zimfw.zsh" ]]; then
  curl -fsSL --connect-timeout 5 --max-time 30 --create-dirs \
    -o "$ZIM_HOME/zimfw.zsh" \
    https://github.com/zimfw/zimfw/releases/latest/download/zimfw.zsh 2>/dev/null
fi
if [[ -e "$ZIM_HOME/zimfw.zsh" ]]; then
  if [[ ! "$ZIM_HOME/init.zsh" -nt "${ZDOTDIR:-$HOME}/.zimrc" ]]; then
    source "$ZIM_HOME/zimfw.zsh" init -q
  fi
  [[ -f "$ZIM_HOME/init.zsh" ]] && source "$ZIM_HOME/init.zsh"
fi

# ---------------------------------------------------------------------------
# Vi mode
# ---------------------------------------------------------------------------
set -o vi
KEYTIMEOUT=1                                   # fast <Esc> into normal mode
bindkey -v '^?' backward-delete-char           # backspace past insert point
bindkey -v '^H' backward-delete-char
bindkey -v '^R' history-incremental-search-backward
bindkey -v '^S' history-incremental-search-forward
bindkey -a '/'  history-incremental-search-backward
bindkey -a '?'  history-incremental-search-forward
# history-substring-search: type a prefix, then k/j (normal) or Up/Down.
if (( $+widgets[history-substring-search-up] )); then
  bindkey -a 'k' history-substring-search-up
  bindkey -a 'j' history-substring-search-down
  bindkey '^[[A' history-substring-search-up
  bindkey '^[[B' history-substring-search-down
fi

# ---------------------------------------------------------------------------
# History
# ---------------------------------------------------------------------------
HISTSIZE=100000
SAVEHIST=100000
setopt HIST_IGNORE_ALL_DUPS HIST_REDUCE_BLANKS SHARE_HISTORY

export EDITOR="vim"

# Per-machine overrides.
[[ -f "$HOME/.zshrc.local" ]] && source "$HOME/.zshrc.local"
