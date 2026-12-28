### swenv script ###
alias swenv=". swenv"

### zsh and nvim ###
alias l="lsd -l"
alias ll="lsd -la"
alias vim="nvim"

### ease k8s debug pod ###
alias kdebug="kubectl run tool-vmarlier --image=nicolaka/netshoot -l sidecar.istio.io/inject=false -l pleo.io/security-level=public -i --tty --rm"
alias etcd-debug="kubectl -n admin run -it --rm "etcdctl-vmarlier" \
        --image=quay.io/coreos/etcd:v3.3.10 \
        --env=ETCDCTL_API=3 \
        --env=ETCDCTL_ENDPOINTS="http://etcd-minio.etcd.svc.cluster.local:2379" \
        -- sh"
alias kgetpdb="kubectl get pdb -A -o json | jq -r '.items[] | select(.status.disruptionsAllowed == 0) | .metadata.name'"
alias kaf="kubectl apply -f"
alias kdf="kubectl delete -f"

### Harness shorthand ###
alias claud=claude

### Claude accounts (cswap slots), this terminal only ###
claude-pleo() { cswap run 1 -- "$@"; }
claude-perso() { cswap run 2 -- "$@"; }

###
alias grep="rg"
alias kubectl=kubecolor
