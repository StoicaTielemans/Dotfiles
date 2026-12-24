



# =====================
# fastfetch on every new Ghostty terminal (macOS config: ~/.config/fastfetch/config.jsonc)
# Must run BEFORE the Powerlevel10k instant prompt, which forbids console output after it starts.
# Only for interactive shells attached to a terminal, so scripts and tools are not affected.
# =====================
if [[ "$TERM_PROGRAM" == "ghostty" && -o interactive && -t 1 ]] && command -v fastfetch >/dev/null 2>&1; then
  fastfetch
fi

# =====================
# Powerlevel10k configuration
# =====================
# Suppress instant prompt console output warnings
typeset -g POWERLEVEL9K_INSTANT_PROMPT=quiet

# =====================
# Powerlevel10k instant prompt
# =====================
if [[ -r "${XDG_CACHE_HOME:-$HOME/.cache}/p10k-instant-prompt-${(%):-%n}.zsh" ]]; then
  source "${XDG_CACHE_HOME:-$HOME/.cache}/p10k-instant-prompt-${(%):-%n}.zsh"
fi

# =====================
# PATH
# =====================
# Load Angular CLI autocompletion.
# source <(ng completion script)
export PATH=$PATH:$(npm config get prefix)/bin
export PATH=/home/stick/.cargo/bin:$PATH
export PATH=$PATH:$HOME/go/bin
export DENO_INSTALL="$HOME/.deno"
export PATH="$DENO_INSTALL/bin:$PATH"
export VCPKG_ROOT=~/vcpkg

# =====================
# History options
# =====================
HISTFILE=~/.histfile
HISTSIZE=5000
SAVEHIST=$HISTSIZE
setopt appendhistory sharehistory hist_ignore_space \
       hist_ignore_all_dups hist_save_no_dups hist_ignore_dups hist_find_no_dups

# =====================
# Completion styling
# =====================
zstyle ':completion:*' matcher-list 'm:{a-z}={A-Za-Z}'
zstyle ':completion:*' list-colors "${(s.:.)LS_COLORS}"

# =====================
# Keybindings
# =====================
if [[ -z "$NVIM" ]]; then
  bindkey -v
fi
bindkey '^p' history-search-backward
bindkey '^n' history-search-forward

# =====================
# Editor
# =====================
export EDITOR="nvim"
export VISUAL="nvim"

# =====================
# Aliases
# =====================
alias ls='eza'
alias ll='eza -al'
alias tree='eza --tree'
alias df='duf'
alias t='trash'

alias scanIp='sudo arp-scan --localnet '
alias tm='tmux'
alias cheat='cht.sh'
alias lg='lazygit'
alias sail='[ -f sail ] && bash sail || bash vendor/bin/sail'
alias r2modman='r2modman --no-sandbox'
alias XRDP='sudo systemctl start xrdp.service'
alias vnat='sudo virsh net-start default'
alias virtual-mic='pactl load-module module-null-sink sink_name=virtual-mic sink_properties=device.description="Virtual_Microphone"'
alias powermenu='~/.config/i3/scripts/powermenu'
alias powerprofile='~/.config/i3/scripts/power-profiles'
alias p-intellij='prime-run /home/stick/.local/share/JetBrains/Toolbox/apps/intellij-idea-ultimate/bin/idea'
alias p-php='prime-run /home/stick/.local/share/JetBrains/Toolbox/apps/phpstorm/bin/phpstorm'
alias vih='vi ~/.config/hypr/hyprland.conf'
alias autoClicker='bash ~/.config/hypr/autoClicker.sh'
alias fa='fastanime anilist'
alias ollama-llm="bash ~/Documents/ollama.sh"

# =====================
# Yazi integration
# =====================
function y() {
	local tmp="$(mktemp -t "yazi-cwd.XXXXXX")" cwd
	yazi "$@" --cwd-file="$tmp"
	IFS= read -r -d '' cwd < "$tmp"
	[ -n "$cwd" ] && [ "$cwd" != "$PWD" ] && builtin cd -- "$cwd"
	rm -f -- "$tmp"
}

# =====================
# SSH / SSHFS functions
# =====================
sshfs_laptop() {
    if [ -z "$1" ]; then
        echo "Please provide the last number of the IP address"
        sshfs -o sshfs_debug -o LogLevel=DEBUG -oAddressFamily=inet stick@192.168.0.136:/mnt/windows ~/remote_desktop/ 
        return 1
    fi
    sshfs -o sshfs_debug -o LogLevel=DEBUG -oAddressFamily=inet stick@192.168.0.$1:/home/stick/Documents remote_desktop/
}
ssh_laptop() {
    if [ -z "$1" ]; then
        echo "Please provide the last number of the IP address"
        ssh stick@192.168.0.249
        return 1
    fi
    ssh stick@192.168.0.$1
}

# =====================
# Remove installed package via fzf
# =====================
remove-pkg() {
  local pkg
  pkg=$(expac -H M "%n\t%m" $(pacman -Qe) | \
    fzf --with-nth=1 \
        --preview 'pacman -Qi $(echo {} | cut -f1)' \
        --preview-window=wrap | cut -f1)

  if [[ -n "$pkg" ]]; then
    read -q "confirm?Really remove $pkg? [y/N]: "
    echo
    if [[ "$confirm" =~ ^[yY]$ ]]; then
      sudo pacman -Rns "$pkg"
    else
      echo "Aborted."
    fi
  fi
}

# =====================
# Theme settings
# =====================
export GTK_THEME="catppuccin-mocha-lavender-standard+default"
export GTK_ICON_THEME="Fluent-purple-dark"
export XCURSOR_THEME="Fluent-purple-dark"
export XCURSOR_SIZE=24

# =====================
# Fuzzy finder
# =====================
source <(fzf --zsh)

# =====================
# Zinit plugin manager
# =====================
if [[ -f "$HOME/.local/share/zinit/zinit.git/zinit.zsh" ]]; then
    source "$HOME/.local/share/zinit/zinit.git/zinit.zsh"
    autoload -Uz _zinit
    (( ${+_comps} )) && _comps[zinit]=_zinit

    # Powerlevel10k
    zinit ice depth=1; zinit light romkatv/powerlevel10k

    # Zsh plugins
    zinit light zsh-users/zsh-completions
    zinit light zsh-users/zsh-autosuggestions
    ZSH_AUTOSUGGEST_HIGHLIGHT_STYLE="fg=#fff,bg=#11111b,bold,underline"

    if [[ -z "$NVIM" ]]; then
        zinit ice depth=1
        zinit light jeffreytse/zsh-vi-mode
    fi

    zinit light zsh-users/zsh-syntax-highlighting
fi

# =====================
# Zoxide
# =====================
eval "$(zoxide init zsh)"

# =====================
# Envman
# =====================
[ -s "$HOME/.config/envman/load.sh" ] && source "$HOME/.config/envman/load.sh"

# =====================
# Completion system
# =====================
fpath=(~/.zsh/completions $fpath)
autoload -U compinit && compinit
zstyle :compinstall filename '/home/stick/.zshrc'

# =====================
# Powerlevel10k prompt config
# =====================
[[ ! -f ~/.p10k.zsh ]] || source ~/.p10k.zsh

# =====================
# Keyboard: Vi mode (Alacritty / Zsh)
# =====================
bindkey -v
bindkey '^p' history-search-backward
bindkey '^n' history-search-forward

#THIS MUST BE AT THE END OF THE FILE FOR SDKMAN TO WORK!!!
export SDKMAN_DIR="$HOME/.sdkman"
[[ -s "$HOME/.sdkman/bin/sdkman-init.sh" ]] && source "$HOME/.sdkman/bin/sdkman-init.sh"
eval "$(/opt/homebrew/bin/brew shellenv)"

. "$HOME/.cargo/env"
source $HOME/.cargo/env
export COGNITO_TEST_USERNAME="it-test+ginterieur@as-one.be"
export COGNITO_TEST_PASSWORD="MwuMb*1Mkw5j"
export PATH="/opt/homebrew/opt/libpq/bin:$PATH"
alias aws-login-asone-playground="export AWS_PROFILE=asone-playground; aws sso login"
alias aws-login-asone-prod="export AWS_PROFILE=asone-prod; aws sso login"
alias aws-login-asone-tda="export AWS_PROFILE=asone-tda; aws sso login"
alias aws-login-bytestream="export AWS_PROFILE=bytestream; aws sso login"
alias aws-logout="aws sso logout"

# SSH tunnel to the staging RDS database (localhost:5433 -> staging)
alias gint-staging-tunnel='ssh -i ~/.ssh/mykey.pem -N -L 5433:gint-backend-staging.cxmiycq8krpj.eu-west-1.rds.amazonaws.com:5432 ec2-user@34.253.203.47.'

# SSH tunnel to the dev RDS database (localhost:5434 -> dev)
alias gint-dev-tunnel='ssh -i ~/.ssh/mykey.pem -N -L 5434:gint-backend-dev.cxmiycq8krpj.eu-west-1.rds.amazonaws.com:5432 ec2-user@3.253.41.86'

# Short summary of changed files and lines in the working tree
alias git-changes='git diff HEAD --shortstat'

# Undo the last N commits but keep their changes staged (default 1): git-soft-reset 3
git-soft-reset() {
  local n="${1:-1}"
  if [[ ! "$n" =~ ^[1-9][0-9]*$ ]]; then
    echo "usage: git-soft-reset [number of commits, default 1]" >&2
    return 1
  fi
  git reset --soft "HEAD~$n"
}

# Undo every consecutive git-soft-reset / git reset: put the branch back to where it was before
# the resets (all commits committed again). Walks the HEAD reflog, so repeated resets are undone at once.
git-undo-soft-reset() {
  local i=0 msg
  while msg=$(git reflog show HEAD -n 1 --skip="$i" --format=%gs 2>/dev/null) && [[ "$msg" == "reset: moving to"* ]]; do
    ((i++))
  done
  if (( i == 0 )); then
    echo "git-undo-soft-reset: no recent reset to undo" >&2
    return 1
  fi
  git reset --soft "HEAD@{$i}"
}

# Ghostty: rotate animated background shader (Ghostty keybind alt+s sends CSI 9001~)
ghostty-next-shader() {
  ~/.config/ghostty/switch-shader.sh next >/dev/null 2>&1
  zle -I
}
zle -N ghostty-next-shader
bindkey -M viins '^[[9001~' ghostty-next-shader
bindkey -M vicmd '^[[9001~' ghostty-next-shader

# Ghostty: pick a random cloud palette (sunset_train shader) whenever a new Ghostty shell starts
if [[ "$TERM_PROGRAM" == "ghostty" && -z "$GHOSTTY_PALETTE_SHUFFLED" ]]; then
  export GHOSTTY_PALETTE_SHUFFLED=1
  ( ~/.config/ghostty/switch-shader.sh shuffle >/dev/null 2>&1 & )
fi
export PATH="$HOME/.local/bin:$PATH"
