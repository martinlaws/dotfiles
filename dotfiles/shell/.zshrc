# Initialize completion system
# ⚠ Any fpath addition must come BEFORE compinit or its completions are invisible.
# Docker Desktop appends its own fpath+compinit to the bottom of this file when
# it starts (2026-08-13); folded in here instead, because appending after line 3
# meant compinit ran twice on every shell.
[ -d "$HOME/.docker/completions" ] && fpath=("$HOME/.docker/completions" $fpath)
autoload -Uz compinit
compinit

# Shell options for Claude Code's Bash tool (card 6e, technical/2026-11-11-dx-review/lanes/gates.settings-proposal.md §G):
# an unmatched glob passes through instead of aborting the command, and a word
# starting with = stays a word. Added 2026-12-19 at Martin's ask (/garden quick).
unsetopt EQUALS NOMATCH

# Aliases
alias mbrew="arch -arm64 brew"
alias lfg="claude --dangerously-skip-permissions"
alias chaos="cd ~/code/chaos && claude"   # one keystroke into the knowledge base

# Add a default scripts folder to $PATH
path+=($HOME/.bin)

[[ -x /opt/homebrew/bin/brew ]] && eval $(/opt/homebrew/bin/brew shellenv)

# fnm (Fast Node Manager) - Rust-based Node version manager
eval "$(fnm env --use-on-cd)"

# Global npm modules on Node's search path, so `require('playwright')` works from
# any folder (scripts/install-playwright.sh). fnm's default ALIAS, not `which
# node`, which is per-shell. A project's own node_modules still wins.
export NODE_PATH="$HOME/.local/share/fnm/aliases/default/lib/node_modules"

eval "$(starship init zsh)"

# Modern CLI tools (guarded so a fresh shell pre-install doesn't error)
command -v zoxide >/dev/null && eval "$(zoxide init zsh)"   # z <partial> to jump
command -v atuin  >/dev/null && eval "$(atuin init zsh)"    # ctrl-R history search
if command -v fzf >/dev/null; then
  source <(fzf --zsh) 2>/dev/null                           # ctrl-T / ctrl-R / alt-C
fi

# eza / bat aliases (only if installed)
if command -v eza >/dev/null; then
  alias ls="eza --group-directories-first"
  alias ll="eza -la --group-directories-first --git"
  alias lt="eza --tree --level=2"
fi
command -v bat >/dev/null && alias cat="bat --paging=never"

export PATH="$HOME/.bin:$PATH"
export PATH="$HOME/.local/bin:$PATH"

# pnpm
export PNPM_HOME="/Users/mlaws/Library/pnpm"
case ":$PATH:" in
  *":$PNPM_HOME:"*) ;;
  *) export PATH="$PNPM_HOME:$PATH" ;;
esac
# pnpm end

# rbenv only where it's installed (it isn't in the Brewfile, so not every Mac has it)
command -v rbenv >/dev/null && eval "$(rbenv init - zsh)"

# Load local overrides if they exist (last, so they win)
[ -f ~/.zshrc.local ] && source ~/.zshrc.local
