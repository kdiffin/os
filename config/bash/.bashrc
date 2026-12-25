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
[[ -d "$HOME/.config/emacs/bin" && ":$PATH:" != *":$HOME/.config/emacs/bin:"* ]] && export PATH="$HOME/.config/emacs/bin:$PATH"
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
alias k='kubectl'
alias kgp='kubectl get pods'
alias kgs='kubectl get svc'
alias kga='kubectl get all'

# Bash completion
if [[ -r /usr/share/bash-completion/bash_completion ]]; then
    source /usr/share/bash-completion/bash_completion
fi

# Completion for the unified `os` CLI
_os_complete() {
    local cur prev
    cur="${COMP_WORDS[COMP_CWORD]}"
    prev="${COMP_WORDS[COMP_CWORD-1]}"

    if (( COMP_CWORD == 1 )); then
        COMPREPLY=( $(compgen -W "status fetch bt theme lock map reconcile apply help" -- "$cur") )
        return
    fi

    case "${COMP_WORDS[1]}" in
        bt)
            if (( COMP_CWORD == 2 )); then
                COMPREPLY=( $(compgen -W "status on off scan devices connect disconnect ctl tui help" -- "$cur") )
            elif (( COMP_CWORD == 3 )) && [[ "$prev" == "connect" || "$prev" == "disconnect" ]]; then
                local macs
                macs="$(bluetoothctl devices 2>/dev/null | awk '{print $2}' || true)"
                COMPREPLY=( $(compgen -W "$macs" -- "$cur") )
            fi
            ;;
        theme)
            (( COMP_CWORD == 2 )) && COMPREPLY=( $(compgen -W "dark light toggle status" -- "$cur") )
            ;;
        apply)
            (( COMP_CWORD == 2 )) && COMPREPLY=( $(compgen -W "sway emacs power login sys links" -- "$cur") )
            ;;
        reconcile)
            COMPREPLY=( $(compgen -W "--status --sync --push --watch --help" -- "$cur") )
            ;;
    esac
}
complete -F _os_complete os

# Minimal Void PS1 & fzf theme (adapts live to ~/.config/theme/current)
PROMPT_DIRTRIM=3
_LAST_VOID_THEME=""

_apply_fzf_theme() {
    local theme="${1:-dark}"
    [[ "$theme" == "$_LAST_VOID_THEME" ]] && return
    _LAST_VOID_THEME="$theme"
    if [[ "$theme" == "light" ]]; then
        export FZF_DEFAULT_OPTS='--height 40% --layout=reverse --border=sharp --color=bg:#efefea,bg+:#d4d4cc,fg:#1a1a1a,fg+:#000000,hl:#2b6b47,hl+:#000000,info:#6e6e68,prompt:#000000,pointer:#000000,marker:#2b6b47,spinner:#2b6b47,header:#6e6e68,border:#9a9a94,gutter:#efefea'
    else
        export FZF_DEFAULT_OPTS='--height 40% --layout=reverse --border=sharp --color=bg+:#3a3a3a,fg:#d0d0d0,fg+:#ffffff,hl:#78a88c,hl+:#ffffff,info:#666666,prompt:#ffffff,pointer:#ffffff,marker:#78a88c,spinner:#78a88c,header:#666666,border:#4a4a4a'
    fi
}

_set_ps1() {
    local status=$?
    local theme="dark"
    local theme_file="${XDG_CONFIG_HOME:-$HOME/.config}/theme/current"
    if [[ -r "$theme_file" ]]; then
        read -r theme < "$theme_file" || true
    fi
    [[ "$theme" == "light" ]] || theme="dark"
    [[ "$theme" != "$_LAST_VOID_THEME" ]] && _apply_fzf_theme "$theme"

    local reset='\[\e[0m\]'
    local path_color='\[\e[1;37m\]'
    local glyph_default='\[\e[37m\]'
    if [[ "$theme" == "light" ]]; then
        path_color='\[\e[1;30m\]'
        glyph_default='\[\e[30m\]'
    fi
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

    local glyph_color="$glyph_default"
    (( status != 0 )) && glyph_color="$red"

    PS1="${host_part}${path_color}\w${reset}${git_part} ${glyph_color}›${reset} "
}

PROMPT_COMMAND="_set_ps1"

# fzf (Ctrl+R history, Ctrl+T files with bat preview, Alt+C cd)
if command -v fzf >/dev/null 2>&1; then
    export FZF_DEFAULT_COMMAND='fd --type f --hidden --exclude .git'
    export FZF_CTRL_T_COMMAND="$FZF_DEFAULT_COMMAND"
    export FZF_CTRL_T_OPTS="--preview 'bat --style=numbers --color=always --line-range :120 {} 2>/dev/null || head -n 120 {}'"
    _init_theme="dark"
    _init_theme_file="${XDG_CONFIG_HOME:-$HOME/.config}/theme/current"
    [[ -r "$_init_theme_file" ]] && read -r _init_theme < "$_init_theme_file"
    _apply_fzf_theme "$_init_theme"
    unset _init_theme _init_theme_file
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

export PATH=/home/kdiffin/bin:$PATH

[[ -e "/home/kdiffin/lib/oracle-cli/lib/python3.14/site-packages/oci_cli/bin/oci_autocomplete.sh" ]] && source "/home/kdiffin/lib/oracle-cli/lib/python3.14/site-packages/oci_cli/bin/oci_autocomplete.sh"
