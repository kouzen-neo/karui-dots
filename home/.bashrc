#
# ~/.bashrc
#

# If not running interactively, don't do anything
[[ $- != *i* ]] && return

alias ls='ls --color=auto'
alias grep='rg'
PS1='[\u@\h \W]\$ '

export NVM_DIR="$HOME/.nvm"
[ -s "$NVM_DIR/nvm.sh" ] && \. "$NVM_DIR/nvm.sh"  # This loads nvm
[ -s "$NVM_DIR/bash_completion" ] && \. "$NVM_DIR/bash_completion"  # This loads nvm bash_completion

# uv
export PATH="$HOME/.local/bin:$PATH"

ufw() {
  if [ "$1" = "open" ]; then
    shift
    local port="${1:-}"
    [ -z "$port" ] && echo "Usage: ufw open <port> [comment]" && return 1
    shift
    sudo /usr/bin/ufw allow "$port" comment "${*:-Port $port}"
  elif [ "$1" = "close" ]; then
    shift
    local port="${1:-}"
    [ -z "$port" ] && echo "Usage: ufw close <port>" && return 1
    local clean_port="${port%/*}"
    sudo /usr/bin/ufw delete allow "$port" >/dev/null 2>&1 || true
    sudo bash -c "/usr/bin/ufw status numbered | grep -E '\b$clean_port(/tcp|/udp)?\b' | awk -F'[][]' '{print \$2}' | sort -rn | while read -r n; do [ -n \"\$n\" ] && echo 'y' | /usr/bin/ufw delete \"\$n\" >/dev/null 2>&1; done"
    echo "Closed port $port in UFW."
  else
    sudo /usr/bin/ufw "$@"
  fi
}
