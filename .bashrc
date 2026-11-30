export PATH="$HOME/.local/bin:$PATH"
export PATH=$HOME/bin:$PATH

# Java & Android SDK
export JAVA_HOME="/home/hime/.jdks/temurin-17"
export ANDROID_HOME="/home/hime/Android/Sdk"
export ANDROID_SDK_ROOT="/home/hime/Android/Sdk"
export PATH="$JAVA_HOME/bin:$ANDROID_HOME/platform-tools:$ANDROID_HOME/cmdline-tools/latest/bin:$PATH"


# Auto-activate/deactivate Python virtual environments (.venv or venv)
auto_venv() {
    local venv_path=""
    if [ -d ".venv" ] && [ -f ".venv/bin/activate" ]; then
        venv_path="$PWD/.venv"
    elif [ -d "venv" ] && [ -f "venv/bin/activate" ]; then
        venv_path="$PWD/venv"
    fi

    if [ -n "$venv_path" ]; then
        if [ "$VIRTUAL_ENV" != "$venv_path" ]; then
            source "$venv_path/bin/activate"
        fi
    elif [ -n "$VIRTUAL_ENV" ]; then
        case "$PWD" in
            "$(dirname "$VIRTUAL_ENV")"*) ;;
            *) deactivate 2>/dev/null ;;
        esac
    fi
}

PROMPT_COMMAND+=("auto_venv")
auto_venv

if [ -x /usr/bin/dircolors ]; then
  test -r ~/.dircolors && eval "$(dircolors -b ~/.dircolors)" || eval "$(dircolors -b)"
  alias ls='ls --color=auto'
  alias grep='grep --color=auto'
  alias fgrep='fgrep --color=auto'
  alias egrep='egrep --color=auto'
fi

alias ll='ls -alF'
alias la='ls -A'
alias l='ls -CF'
alias z='clear'
alias tempswap='~/.scripts/temp-swap.sh'
alias cleancache='~/.scripts/cleancache.sh'

clear
fastfetch
eval "$(oh-my-posh init bash --config ~/.config/oh-my-posh/bubblesextra.omp.json)"
export PATH="$HOME/flutter/bin:$PATH"
export PATH="$HOME/.local/bin:$PATH"
