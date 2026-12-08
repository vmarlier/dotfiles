### OH MY ZSH ###
export ZSH="/Users/$USER/.oh-my-zsh"
export ZSH_DISABLE_COMPFIX=true
export DISABLE_AUTO_TITLE=true

### Golang paths ###
export GO111MODULE=on
export PATH=$PATH:$HOME/go/bin/
export GOPATH=$HOME/go
export GOPRIVATE=github.com/pleo-io
export GOBIN=$HOME/go/bin

### Ruby gems path
export PATH=$PATH:/usr/local/lib/ruby/gems/2.6.0/bin

### Yarn path
export PATH=$PATH:$HOME/.yarn/bin

### Local secrets (~/.env, created from .env.tpl by install.sh)
if [ -f "$HOME/.env" ]; then
  set -a
  source "$HOME/.env"
  set +a
fi

### Common
export EDITOR="nvim"

# deal with helmrelease from fluxv1 and fluxv2
export hr="helmrelease.helm.toolkit.fluxcd.io"

# krew
export PATH="${KREW_ROOT:-$HOME/.krew}/bin:$PATH:$GOBIN"

# brew
export HOMEBREW_NO_AUTO_UPDATE=1
export PATH="/opt/homebrew/bin:$PATH"

# default editor for man
export MANPAGER="nvim +Man!"

# Github PAT
export GITHUB_PERSONAL_ACCESS_TOKEN="$(security find-generic-password -a $USER -s github-pat -w 2>/dev/null)"
