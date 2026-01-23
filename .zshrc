# Load environment variables and aliases
source ~/.exports
source ~/.aliases

# Oh-My-Zsh configuration
export ZSH="$HOME/.oh-my-zsh"
ZSH_THEME="" # Using Starship instead

# Plugin list
plugins=(
  git 
  kubectl 
  terraform 
  extract 
  sudo
  zsh-autosuggestions
  zsh-syntax-highlighting
)

source $ZSH/oh-my-zsh.sh

# Tool initializations
eval "$(zoxide init zsh)"
eval "$(direnv hook zsh)"
eval "$(starship init zsh)"
eval "$(uv generate-shell-completion zsh)"

# GPG configuration
export GPG_TTY=$(tty)

# Key bindings
bindkey "^[^[[D" backward-word
bindkey "^[^[[C" forward-word

# Helper functions
fkill() {
    local pid
    pid=$(ps -ef | sed 1d | fzf -m | awk '{print $2}')
    if [ "x$pid" != "x" ]; then
        echo $pid | xargs kill -${1:-9}
    fi
}
