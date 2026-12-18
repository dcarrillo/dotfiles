#zmodload zsh/zprof

# Enable Powerlevel10k instant prompt.uld stay close to the top of ~/.zshrc.
# Initialization code that may require console input (password prompts, [y/n]
# confirmations, etc.) must go above this block; everything else may go below.
if [[ -r "${XDG_CACHE_HOME:-$HOME/.cache}/p10k-instant-prompt-${(%):-%n}.zsh" ]]; then
  source "${XDG_CACHE_HOME:-$HOME/.cache}/p10k-instant-prompt-${(%):-%n}.zsh"
fi

# Add homebrew-installed package completions to fpath
if command -v brew > /dev/null; then
  export BREW_PREFIX=$(brew --prefix)
  fpath+=$(brew --prefix)/share/zsh/site-functions
fi

# Source Prezto.
if [[ -s "${ZDOTDIR:-$HOME}/.zprezto/init.zsh" ]]; then
  source "${ZDOTDIR:-$HOME}/.zprezto/init.zsh"
fi

# ZSH customs

export PATH="${PATH}:${HOME}/bin:${HOME}/.krew/bin:${HOME}/go/bin:${HOME}/.local/bin"

setopt clobber
zstyle ':completion:*' rehash true
zstyle ':completion:*' special-dirs true

# export HISTFILE=~/.zsh_history
# export HISTFILESIZE=100000
# export HISTSIZE=100000

unsetopt correct
unsetopt correctall
DISABLE_CORRECTION="true"
PROMPT_EOL_MARK=''

##### aliases ######

alias atuin_delete='atuin search --delete --search-mode=full-text'
alias atuin_search='atuin search --search-mode=full-text'
alias bat='bat --style=plain --paging=never --theme=Nord'
alias batdiff='bat --style=changes --paging=never --theme=Nord'
alias bkpwd='rm -rf ${PWD}.bak ; cp -a $PWD{,.bak}'
alias chromium-socks='chromium --proxy-server=socks://localhost:3000'
alias curlh='curl -sD - -o /dev/null'
alias curlr='curl -o /dev/null -w "\n\nCode:   \t%{http_code}\n\nDNS:    \t%{time_namelookup}\nConnect:\t%{time_connect}\nStartTransfer:\t%{time_starttransfer} (PreTransfer:%{time_pretransfer})\nTotal:   \t%{time_total}\n\n"'
alias disable-hl='ZSH_HIGHLIGHT_MAXLENGTH=0'
alias dkillall='docker rm -f $(docker ps -qa)'
alias dexists='docker buildx imagetools inspect'
alias duh='du -sch .[!.]* *'
alias export_sso_creds='eval $(aws-export-credentials --env-export)'
alias fdh='fd --hidden --no-ignore --exclude .git'
alias gb="git checkout \$(git branch -avv | fzf +m | awk '{print \$1}')"
alias gitami="git var GIT_AUTHOR_IDENT"
alias icat='kitten icat --align=left'
alias idiff='kitten diff'
alias issh='kitten ssh'
alias k=kubectl
alias kgy='kubectl get -o yaml'
alias kready='kubectl get --raw="/readyz?verbose"'
case $(uname) in
  Darwin) alias ls='$BREW_PREFIX/bin/gls --group-directories-first --color=auto --hyperlink=auto' ;;
  Linux)  alias ls='ls --group-directories-first --color=auto --hyperlink=auto'
          alias open='xdg-open' ;;
esac
alias neovim=nvim
alias rgh="rg --hidden --glob '!.git/' --no-ignore-vcs"
alias tf=terraform
alias tfa='terraform apply -auto-approve'
alias tfp='terraform plan'
alias vim=nvim
alias yayU='yay -Suy --noconfirm'
alias inlyne='inlyne --scale 2 --theme dark'
alias tbo='terminal-browser open'

##### Functions to be used from command line #####

dexec () {
  local cid
  local cmd=("$@")

  if [ -z "$1" ]; then
    cmd=(bash)
  fi

  cid=$(docker ps -a | sed 1d | fzf -1 | awk '{print $1}')

  [ -n "$cid" ] && docker exec -ti "$cid" "${cmd[@]}"
}

kexec () {
  local cid
  local cmd=("$@")

  if [ -z "$1" ]; then
    cmd=(sh)
  fi

  cid=$(kubectl get pods | sed 1d | fzf -1 | awk '{print $1}')

  [ -n "$cid" ] && kubectl exec -ti "$cid" -- "${cmd[@]}"
}

knodes () {
    {
        echo -e "Name\tType\tNodePool\tNodeClass\tCapacity\tRegistered\tInitialized\tCreationTime\tImage"
        kubectl get node --sort-by metadata.creationTimestamp -o json \
        | jq -r '.items[] | {
            name:.metadata.name,
            type:.metadata.labels."beta.kubernetes.io/instance-type",
            karpenter:.metadata.labels."karpenter.sh/nodepool",
            nodeclass:.metadata.labels."eks.amazonaws.com/nodeclass",
            capacity:.metadata.labels."karpenter.sh/capacity-type",
            registered:.metadata.labels."karpenter.sh/registered",
            initialized:.metadata.labels."karpenter.sh/initialized",
            creationTimestamp:.metadata.creationTimestamp,
            image:.status.nodeInfo.osImage,
        } | [.name,.type,.karpenter,.nodeclass,.capacity,.registered,.initialized,.creationTimestamp,.image] | @tsv'
    } | column -t
}

kpretty () {
    kubectl get -o yaml $* | kubectl neat | bat --language=yaml
}

siteinfo () {
  local url=$(echo "$1" | sed 's#^https\?://##')
  local ip="$(dig +short "$url" | tail -1)"

  whois "$ip"
  echo "Technology detected for $url with IP $ip"
  httpx-toolkit -silent -json -follow-redirects -ip -tech-detect -target "$url" | jq -rc '.tech'
}

##### default apps #####

export EDITOR='nvim'
export VISUAL='nvim'
export PAGER='less'

##### fzf #####

case $(uname) in
  Darwin) source "$BREW_PREFIX/opt/fzf/shell/key-bindings.zsh"
          source "$BREW_PREFIX/opt/fzf/shell/completion.zsh" ;;
  Linux)  source /usr/share/fzf/key-bindings.zsh
          source /usr/share/fzf/completion.zsh ;;
esac

fzf-file-widget-hidden () {
  FZF_CTRL_T_COMMAND="fd --type file --follow --hidden" fzf-file-widget
}

export FZF_DEFAULT_COMMAND="fd --type file --follow"
export FZF_DEFAULT_OPTS="-m --reverse \
                        --color 'info:#00AAFF,prompt:#FFFFFF,pointer:#00AAFF,hl:#1AE51A,hl+:#1AE51A' \
                        --tabstop=4"
                        # --bind 'ctrl-o:execute(xdg-open {})+abort,ctrl-e:execute({})+abort,ctrl-y:execute(echo {} | xclip -selection clipboard -in)+abort'"
export FZF_CTRL_T_OPTS="--no-height --preview '[[ \$(file --mime {}) =~ binary ]] && echo {} is a binary file || pygmentize {} 2> /dev/null | head -500'"
export FZF_CTRL_T_COMMAND="$FZF_DEFAULT_COMMAND"

bindkey '^P' fzf-file-widget
zle     -N   fzf-file-widget-hidden
bindkey '^H' fzf-file-widget-hidden

## direnv

eval "$(direnv hook zsh)"

# Atuin zsh history

eval "$(atuin init zsh)"

# aws cli zsh autocomplete
case $(uname) in
  Linux) source /usr/bin/aws_zsh_completer.sh ;;
esac

# custom device

source ~/.zshrc_custom

# To customize prompt, run `p10k configure` or edit ~/.p10k.zsh.
[[ ! -f ~/.p10k.zsh ]] || source ~/.p10k.zsh

#zprof
