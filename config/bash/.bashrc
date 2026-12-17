# Minimal Void bash config

# Exit if not interactive
[[ $- != *i* ]] && return

# Disable XON/XOFF flow control so Ctrl+S reaches Neovim
[[ -t 0 ]] && stty -ixon

# Environment
export EDITOR="nvim"
export VISUAL="nvim"
export BAT_THEME="ansi"
[[ ":$PATH:" != *":$HOME/.local/bin:"* ]] && export PATH="$HOME/.local/bin:$PATH"
[[ -d "$HOME/os/bin" && ":$PATH:" != *":$HOME/os/bin:"* ]] && export PATH="$HOME/os/bin:$PATH"

# History
HISTCONTROL=ignoreboth:erasedups
HISTSIZE=10000
HISTFILESIZE=20000
shopt -s histappend checkwinsize

# Aliases
alias ls='ls --color=auto'
alias grep='grep --color=auto'
command -v eza >/dev/null 2>&1 && alias ll='eza -la --group-directories-first'
command -v eza >/dev/null 2>&1 && alias lt='eza --tree --level=2 --group-directories-first'
command -v bat >/dev/null 2>&1 && alias catp='bat --paging=never'
command -v lazygit >/dev/null 2>&1 && alias lg='lazygit'

# Bash completion
if [[ -r /usr/share/bash-completion/bash_completion ]]; then
    source /usr/share/bash-completion/bash_completion
fi

# Minimal Void PS1 (gray & white + subtle git branch + exit status)
PROMPT_DIRTRIM=3

_set_ps1() {
    local status=$?
    local reset='\[\e[0m\]'
    local bold_white='\[\e[1;37m\]'
    local white='\[\e[37m\]'
    local gray='\[\e[90m\]'
    local sage='\[\e[32m\]'
    local sand='\[\e[33m\]'
    local red='\[\e[31m\]'

    local host_part=""
    if [[ -n "$SSH_CONNECTION" ]]; then
        host_part="${gray}\u@\h ${reset}"
    fi

    local git_part=""
    local branch
    if branch=$(git symbolic-ref --short HEAD 2>/dev/null || git rev-parse --short HEAD 2>/dev/null); then
        local dirty=""
        if ! git diff --no-ext-diff --quiet 2>/dev/null || ! git diff --no-ext-diff --cached --quiet 2>/dev/null; then
            dirty="${sand}*"
        fi
        git_part=" ${sage}${branch}${dirty}${reset}"
    fi

    local glyph_color="$white"
    (( status != 0 )) && glyph_color="$red"

    PS1="${host_part}${bold_white}\w${reset}${git_part} ${glyph_color}›${reset} "
}

PROMPT_COMMAND="_set_ps1"

# fzf (Ctrl+R history, Ctrl+T files with bat preview, Alt+C cd)
if command -v fzf >/dev/null 2>&1; then
    export FZF_DEFAULT_COMMAND='fd --type f --hidden --exclude .git'
    export FZF_CTRL_T_COMMAND="$FZF_DEFAULT_COMMAND"
    export FZF_CTRL_T_OPTS="--preview 'bat --style=numbers --color=always --line-range :120 {} 2>/dev/null || head -n 120 {}'"
    export FZF_DEFAULT_OPTS='--height 40% --layout=reverse --border=sharp --color=bg+:#3a3a3a,fg:#d0d0d0,fg+:#ffffff,hl:#78a88c,hl+:#ffffff,info:#666666,prompt:#ffffff,pointer:#ffffff,marker:#78a88c,spinner:#78a88c,header:#666666,border:#4a4a4a'
    eval "$(fzf --bash)"
fi

# Fuzzy open file in nvim
ff() {
    local file
    file=$(fd --type f --hidden --exclude .git | fzf --preview 'bat --style=numbers --color=always --line-range :120 {} 2>/dev/null || head -n 120 {}')
    [[ -n "$file" ]] && nvim "$file"
}

# Live ripgrep + fzf -> open matching line in nvim
frg() {
    local match file line
    match=$(rg --line-number --no-heading --color=always "${*:-}" | fzf --ansi --delimiter : --preview 'bat --style=numbers --color=always --highlight-line {2} {1} 2>/dev/null')
    [[ -z "$match" ]] && return
    file="${match%%:*}"
    line="$(echo "$match" | cut -d: -f2)"
    nvim "+${line}" "$file"
}

# zoxide (z / zi smart cd) — keep after PROMPT_COMMAND so _set_ps1 runs first
if command -v zoxide >/dev/null 2>&1; then
    eval "$(zoxide init bash)"
fi
