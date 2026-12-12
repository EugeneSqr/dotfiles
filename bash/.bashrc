#!/usr/bin/env bash

set -o vi

# private aliases and variables
source "$DOCS_PRIVATE/eugenesqr/configs/bashrc"

# the default value for both HISTSIZE and HISTFILESIZE is 500
# when the number of input commands exceeds this value, bash_history.tmp files get created
# slightly increse the limit to reduce the number of such tmp files
HISTSIZE=1000
HISTFILESIZE=1000

# make sure executables can be run from $HOME/.local/bin
PATH=${PATH}:${HOME}/.local/bin

if [ "$TERM" == "xterm" ]; then
    export TERM=xterm-256color
fi

# input and default editor
EDITOR=vim

# -F: Tells less to automatically exit if the entire content fits on a single screen
# -X: short output stays on top
# -R: colorize the "less" pager by not treating ANSI escape codes as text
export LESS="-FXR"

source "$DOTFILES/bash/tunes.bashrc"
source "$DOTFILES/bash/grc.bashrc"    # colorize some common commands
# colorize git command line
source "$DOTFILES/bash/git-prompt.sh"
Red="\[\033[1;31m\]"
Green="\[\033[1;32m\]"
Reset="\[$(tput sgr0)\]"
export PS1=$Green'\w'$Reset'\n '
export PS1='$(git branch &>/dev/null;\
if [ $? -eq 0 ]; then \
    echo "$(echo `git status` | grep "nothing to commit" > /dev/null 2>&1; \
    if [ "$?" -eq "0" ]; then \
        echo "'$Green'"$(__git_ps1 "%s"); \
    else \
        echo "'$Red'"$(__git_ps1 "%s"); \
    fi) "; \
fi)'$Reset$PS1

# ALIASES
alias treefile="tree --fromfile --dirsfirst -C -a"
ll() {
    ls -la --color --human-readable --group-directories-first "${1:-.}" | less
}
lt() {
    # use fd to respect .gitignore
    # can be turned off with --no-ignore or -I (similar to fd)
    directory=""
    ignore="--ignore"
    while [[ $# -gt 0 ]]; do
      case $1 in
        -I|--no-ignore|--ignore)
          ignore="$1"
          shift
          ;;
        *)
          directory="$1"
          shift
          ;;
      esac
    done
    # use --base-directory instead of [path] postitional argument to apply the directory provided
    # not only to search, but also to the output lines.
    fd "$ignore" --type d --type f --type l --hidden --exclude .git . --base-directory ${directory:-.} | \
        treefile | less
}

alias grep="grep --color"
alias bat="bat -pp"

alias gs="git status --short"
alias gl="git log --oneline"
alias gb="git branch -v"
git_default_branch() {
    # handle "master" or "main" depending on remote repo settings
    git symbolic-ref refs/remotes/origin/HEAD | sed 's|refs/remotes/origin/||'
}
alias gm='git switch $(git_default_branch)'
alias gp="git pull"
alias gmgp="gm && gp"
# diffs
git_diff() {
    cmd="$1"
    shift
    if [ "$#" -eq 0 ]; then
        $cmd
    elif [ "$1" = "--name-only" ]; then
        $cmd --name-only | treefile
    fi
}
gd() {
    git_diff "git diff" "$@"
}
gdm() {
    git_diff "git diff $(git_default_branch)..." "$@"
}
complete -W "--name-only" gd gdm
# prune remote and local branches
gpr() {
    git fetch -p && \
    gone_branches=$(git for-each-ref --format '%(refname) %(upstream:track)' refs/heads | \
        awk '$2 == "[gone]" {sub("refs/heads/", "", $1); print $1}') && \
    git branch -v && \
    for branch in $gone_branches; do
        while true; do
            read -n 1 -p "Delete local branch \"$branch\"? " yn
            printf "\n"
            case $yn in
                [y]* ) git branch -D "$branch"; break;;
                [n]* ) break;;
                * ) printf "Please answer y or n.\n";;
            esac
        done
    done
}
gr() {
    git rebase -i HEAD~"${1:-2}"
}
# add and commit current changes with a timestamp and an optional message
gac() {
  local timestamp
  timestamp=$(date +"%Y-%m-%d %H:%M:%S%z")
  git add . && git commit -m "Update: $timestamp ${*:+($*)}"
}
dot() {
    cd "$DOTFILES"
}
alias dwn="cd $HOME/Downloads"
alias src="cd $HOME/Documents/sources"

alias tms="tmux_run start"
alias tme="tmux_run end"

alias susp="systemctl suspend"

# fuzzy find
eval "$(fzf --bash)"
export FZF_DEFAULT_COMMAND="fd --type f --type l --hidden --follow --exclude .git"
# fzf preview window vim-like scrolling
export FZF_DEFAULT_OPTS="--style full --layout reverse-list --bind ctrl-k:preview-up,\
ctrl-j:preview-down,\
ctrl-u:preview-half-page-up,\
ctrl-d:preview-half-page-down"
export FZF_CTRL_T_OPTS="
    --preview 'bat --style=numbers --color=always {}'"
export FZF_ALT_C_OPTS="
    --preview 'tree --dirsfirst -C {}'"
alias vi='vim -O `fzf --preview "bat --style=-numbers --color=always {}"`'

# python venv
envup() {
    [ ! -d ".venv" ] && python -m venv ".venv"
    source ".venv/bin/activate"
}
envdown() {
    deactivate
    # optional cleanup
    [ "$1" == "-c" ] && envclean
}
envclean() {
    rm -rf ".venv" ".ruff_cache" ".mypy_cache" ".pytest_cache" "__pycache__" "*.egg-info"
}
