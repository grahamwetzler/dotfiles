# ─── Homebrew ────────────────────────────────────────────────────────────────
# brew shellenv exports FPATH, so nested shells inherit the parent's full fpath
# and plugins append to it again. Without dedup, top-level and nested shells
# count different completion files and keep invalidating each other's
# zcompdump, costing a ~300ms rebuild in whichever shell starts next.
typeset -U fpath FPATH

if [[ -x /opt/homebrew/bin/brew ]]; then
  eval "$(/opt/homebrew/bin/brew shellenv)"
fi

# Explicit path for `brew bundle --global`: ~/.homebrew is Claude Code's trust
# store, and its mere existence silently redirects brew's default global
# Brewfile lookup to ~/.homebrew/Brewfile instead of ~/.Brewfile.
export HOMEBREW_BUNDLE_FILE_GLOBAL="$HOME/.Brewfile"
# VS Code extensions are managed by VS Code itself (sync), not tracked here.
export HOMEBREW_BUNDLE_DUMP_NO_VSCODE=1

# ─── Environment ─────────────────────────────────────────────────────────────
# Secrets and machine-local exports (untracked)
[[ -f "$HOME/.env" ]] && source "$HOME/.env"

typeset -U path PATH          # keep PATH entries unique
path=("$HOME/.local/bin" "$HOME/.hunk/bin" $path)
export HUNK_NO_MODIFY_PATH=1   # stop Hunk installer/updates appending to .zshrc

# 1Password SSH agent
_op_sock="$HOME/Library/Group Containers/2BUA8C4S2C.com.1password/t/agent.sock"
[[ -S "$_op_sock" ]] && export SSH_AUTH_SOCK="$_op_sock"
unset _op_sock

export CLICOLOR=1
export BAT_THEME=Dracula

# ─── Plugins (zinit) ─────────────────────────────────────────────────────────
ZINIT_HOME="${XDG_DATA_HOME:-$HOME/.local/share}/zinit/zinit.git"
if [[ ! -d "$ZINIT_HOME/.git" ]]; then
  mkdir -p "$(dirname "$ZINIT_HOME")"
  git clone https://github.com/zdharma-continuum/zinit.git "$ZINIT_HOME"
fi
source "$ZINIT_HOME/zinit.zsh"

# Must be loaded before compinit so its completions land in fpath
zinit light zsh-users/zsh-completions

# ─── Completion ──────────────────────────────────────────────────────────────
ZCOMPDUMP="${XDG_CACHE_HOME:-$HOME/.cache}/zsh/zcompdump"
mkdir -p "${ZCOMPDUMP:h}"
autoload -Uz compinit && compinit -d "$ZCOMPDUMP"
zinit cdreplay -q             # replay compdefs from plugins loaded above

zstyle ':completion:*' matcher-list 'm:{a-z}={A-Za-z}'
zstyle ':completion:*' list-colors "${(s.:.)LS_COLORS}"
zstyle ':completion:*' menu no
zstyle ':fzf-tab:complete:cd:*' fzf-preview 'CLICOLOR_FORCE=1 ls -lah $realpath'

# Plugins that bind widgets; syntax-highlighting must come last
zinit light Aloxaf/fzf-tab
zinit light zsh-users/zsh-autosuggestions
zinit light zsh-users/zsh-syntax-highlighting

# ─── History ─────────────────────────────────────────────────────────────────
HISTFILE=~/.zsh_history
HISTSIZE=5000
SAVEHIST=$HISTSIZE
setopt share_history          # implies append; sync across live sessions
setopt hist_ignore_space
setopt hist_ignore_all_dups
setopt hist_save_no_dups
setopt hist_find_no_dups

# ─── Aliases ─────────────────────────────────────────────────────────────────
command -v bat >/dev/null && alias cat='bat -p'

alias la='ls -lah'
alias ll='ls -llh'
alias hl='rg --passthru'                               # highlight matches
alias dbtf="$HOME/.local/bin/dbt"                      # dbt Fusion

# ─── Tool integrations ───────────────────────────────────────────────────────
if [[ "$TERM_PROGRAM" != "Apple_Terminal" ]] && command -v oh-my-posh >/dev/null; then
  eval "$(oh-my-posh init zsh --config ~/.config/oh-my-posh/omp.yaml)"
fi

[[ -f "$HOME/.cargo/env" ]] && source "$HOME/.cargo/env"

# Ctrl-T: fuzzy-pick a file below the cwd and insert it at the cursor
if command -v fzf >/dev/null; then
  export FZF_CTRL_T_COMMAND='fd --type f --hidden --exclude .git'
  export FZF_CTRL_T_OPTS="--preview 'bat --color=always {}'"
  source <(fzf --zsh)
fi

# atuin last: it rebinds Up and Ctrl-R
[[ -f "$HOME/.atuin/bin/env" ]] && source "$HOME/.atuin/bin/env"
command -v atuin >/dev/null && eval "$(atuin init zsh)"

# ─── Dotfiles auto-update ────────────────────────────────────────────────────
# Fast-forward this repo in the background, at most once every 12h. Never
# blocks the prompt; prints one line when it starts, and another if the pull
# changed something or failed. Details go to the log.
DOTFILES="${DOTFILES:-$HOME/dotfiles}"
DOTFILES_UPDATE_INTERVAL=${DOTFILES_UPDATE_INTERVAL:-43200}

_dotfiles_update() {
  emulate -L zsh
  zmodload zsh/datetime
  zmodload -F zsh/stat b:zstat

  local cache="${XDG_CACHE_HOME:-$HOME/.cache}/dotfiles"
  local stamp="$cache/last-update" lock="$cache/update.lock" log="$cache/update.log"
  mkdir -p "$cache"

  # Throttle: bail if we checked recently
  local -a mtime
  if [[ -f "$stamp" ]]; then
    zstat -A mtime +mtime "$stamp"
    (( EPOCHSECONDS - mtime[1] < DOTFILES_UPDATE_INTERVAL )) && return
  fi

  # Touch first, so a failing remote or dirty tree doesn't retry on every new shell
  touch "$stamp"

  # Only touch a clean tree on a branch that tracks an upstream
  git -C "$DOTFILES" diff --quiet --ignore-submodules HEAD 2>/dev/null || return
  git -C "$DOTFILES" rev-parse --abbrev-ref '@{upstream}' >/dev/null 2>&1 || return

  # One updater at a time, even if several terminals open at once.
  # Reclaim the lock if a previous run was killed before it could clean up.
  if [[ -d "$lock" ]]; then
    zstat -A mtime +mtime "$lock"
    (( EPOCHSECONDS - mtime[1] > 3600 )) && rmdir "$lock" 2>/dev/null
  fi
  mkdir "$lock" 2>/dev/null || return

  # Say so up front: while the pull holds git's locks, a git-aware prompt can stall
  print -P "%F{8}dotfiles: pulling in the background… (log: ${log/#$HOME/~})%f"

  (
    trap "rmdir ${(q)lock} 2>/dev/null" EXIT INT TERM HUP

    local before after
    before=$(git -C "$DOTFILES" rev-parse HEAD)
    print -r -- "── $(strftime '%F %T')" >>"$log"
    if ! GIT_TERMINAL_PROMPT=0 GIT_SSH_COMMAND='ssh -oBatchMode=yes' \
        git -c http.lowSpeedLimit=1000 -c http.lowSpeedTime=15 \
            -C "$DOTFILES" pull --ff-only --quiet >>"$log" 2>&1; then
      print -P "\n%F{red}dotfiles: pull failed, see ${log/#$HOME/~}%f" >/dev/tty
      exit
    fi
    after=$(git -C "$DOTFILES" rev-parse HEAD)

    # New commits may add files that aren't symlinked yet
    if [[ "$before" != "$after" ]]; then
      if command -v stow >/dev/null; then
        local -a pkgs=("$DOTFILES"/*(/N:t))
        # Finder drops .DS_Store into package dirs, and any conflict aborts the whole restow
        if stow -d "$DOTFILES" -t "$HOME" --ignore='\.DS_Store' -R $pkgs >>"$log" 2>&1; then
          print -r -- "updated $before -> $after; restowed ${(j:, :)pkgs}" >>"$log"
        else
          print -r -- "updated $before -> $after; restow FAILED" >>"$log"
          print -P "\n%F{red}dotfiles: restow failed, see ${log/#$HOME/~}%f" >/dev/tty
        fi
      fi
      print -P "\n%F{green}dotfiles: updated ${before:0:7}..${after:0:7}, open a new shell to load%f" >/dev/tty
    fi
  ) >/dev/null 2>&1 &!
}

[[ -o interactive && -d "$DOTFILES/.git" ]] && _dotfiles_update

# Cortex CLI completion (disable via /settings in cortex)
[[ -s ~/.zsh/completions/cortex.zsh ]] && source ~/.zsh/completions/cortex.zsh
# Added by dbt v2 extension (ensure dbt binary dir on PATH)
if [[ ":$PATH:" != *":/Users/graham/.local/bin:"* ]]; then
  export PATH=/Users/graham/.local/bin:"$PATH"
fi
