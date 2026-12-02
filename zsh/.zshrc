# zsh config (yonko). Plain zsh + Starship, no framework.
# Machine-specific lines (nvm, cargo, atuin, work aliases...) go in
# ~/.zshrc.local, which is loaded at the end.

# --- History ------------------------------------------------------------------
HISTFILE="$HOME/.zsh_history"
HISTSIZE=50000
SAVEHIST=50000
setopt share_history hist_ignore_all_dups hist_ignore_space hist_reduce_blanks

# --- Behaviour ------------------------------------------------------------------
setopt auto_cd interactive_comments no_beep
bindkey -e                                   # emacs keys (Ctrl+A/E/R...)
bindkey '^[[1;5C' forward-word               # Ctrl+Right
bindkey '^[[1;5D' backward-word              # Ctrl+Left
bindkey '^[[H' beginning-of-line             # Home
bindkey '^[[F' end-of-line                   # End
bindkey '^[[3~' delete-char                  # Delete

# --- Completion -------------------------------------------------------------------
autoload -Uz compinit && compinit -d "${XDG_CACHE_HOME:-$HOME/.cache}/zcompdump"
zstyle ':completion:*' menu select
zstyle ':completion:*' matcher-list 'm:{a-z}={A-Z}'    # case-insensitive
zstyle ':completion:*' list-colors "${(s.:.)LS_COLORS}"

# --- PATH -----------------------------------------------------------------------
[[ ":$PATH:" == *":$HOME/.local/bin:"* ]] || export PATH="$HOME/.local/bin:$PATH"

# --- Aliases ---------------------------------------------------------------------
if command -v lsd >/dev/null; then
    alias ls='lsd'
    alias l='ls -l'
    alias la='ls -a'
    alias lla='ls -la'
    alias lt='ls --tree'
fi

# --- Plugins (distro packages; paths differ per distro) ---------------------------
for f in /usr/share/zsh-autosuggestions/zsh-autosuggestions.zsh \
         /usr/share/zsh/plugins/zsh-autosuggestions/zsh-autosuggestions.zsh; do
    [[ -r $f ]] && { source "$f"; break; }
done
# Syntax highlighting must be sourced last among plugins.
for f in /usr/share/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh \
         /usr/share/zsh/plugins/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh; do
    [[ -r $f ]] && { source "$f"; break; }
done
unset f

# --- Prompt (config: ~/.config/starship.toml) ----------------------------------
command -v starship >/dev/null && eval "$(starship init zsh)"

# --- Machine-specific -------------------------------------------------------------
[[ -r "$HOME/.zshrc.local" ]] && source "$HOME/.zshrc.local"
