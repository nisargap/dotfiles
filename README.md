# dotfiles

Portable shell setup for new boxes.

- **Oh My Zsh** — core framework (lib defaults, completion, `git` plugin)
- **zim:fw** — manages the theme and extra plugins (`zsh/.zimrc`)
- **Powerlevel9k** — prompt theme, loaded through zim
- **Vi mode** — `set -o vi`, with history search on `/` `?` (normal mode),
  `Ctrl-R`/`Ctrl-S` (insert mode), and prefix search on `k`/`j` and Up/Down

## Install

```sh
git clone https://github.com/nisargap/dotfiles ~/dotfiles
~/dotfiles/install.sh
```

The script installs Oh My Zsh if missing, symlinks `~/.zshrc` and `~/.zimrc`
(backing up anything already there), and installs zim modules.

Powerlevel9k needs a Nerd Font (e.g. MesloLGS NF) selected in your terminal.

## Machine-specific config

Anything private or box-specific — work PATHs, proxies, tokens, aliases — goes
in `~/.zshrc.local`. It's sourced last and is never part of this repo.

## Customizing

- Prompt segments: `POWERLEVEL9K_*` variables at the top of `zsh/.zshrc`
- OMZ plugins: `plugins=(...)` in `zsh/.zshrc`
- Zim modules: edit `zsh/.zimrc`, then run `zimfw install`
