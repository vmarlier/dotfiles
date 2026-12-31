#!/bin/bash

set -euo pipefail

mode=${1:---check}
case "$mode" in
    --check|--apply) ;;
    *) echo "Usage: bash install.sh [--check|--apply]" >&2; exit 2 ;;
esac
[[ $# -le 1 ]] || exit 2

root="${HOME:?}/Git/${USER:?}"
repo="$root/dotfiles"
backups="$root/backups"
custom="${ZSH_CUSTOM:-$HOME/.oh-my-zsh/custom}/plugins"
sre="$root/sre-workstation"
KEYCHAIN_SERVICES=(github-pat grafana-token env0-api-key env0-api-secret incident-io-read-only-token)

die() { echo "Error: $*" >&2; exit 1; }

[[ $OSTYPE == darwin* ]] || die "This bootstrap targets macOS."
[[ -f "$repo/install.sh" && "$0" -ef "$repo/install.sh" ]] ||
    die "Run the reviewed checkout at ~/Git/$USER/dotfiles/install.sh (see README.md)."

link_config() {
    local src=$1 dest=$2
    if [[ ( $phase == install || "$src" == "$repo/"* ) && ! -e "$src" ]]; then
        die "Missing source for ~/${dest#"$HOME"/}"
    elif [[ -L "$dest" && ( "$(readlink "$dest")" == "$src" || "$dest" -ef "$src" ) ]]; then
        return 0
    elif [[ -e "$dest" || -L "$dest" ]]; then
        die "Conflicting destination: ~/${dest#"$HOME"/}. Move it aside manually after review."
    elif [[ $phase == inspect ]]; then
        echo "Would link: ~/${dest#"$HOME"/}"
    else
        ln -s "$src" "$dest"
    fi
}

links() {
    local phase=$1
    link_config "$repo/nvim" "$HOME/.config/nvim"
    link_config "$repo/zsh/.zshrc" "$HOME/.zshrc"
    link_config "$repo/zsh/.zsh_aliases.zshrc" "$HOME/.zsh_aliases.zshrc"
    link_config "$repo/zsh/.zsh_export.zshrc" "$HOME/.zsh_export.zshrc"
    link_config "$repo/asdf/.tool-versions" "$HOME/.tool-versions"
    link_config "$repo/zsh/starship.toml" "$HOME/.config/starship.toml"
    link_config "$repo/brew/Brewfile" "$HOME/.config/Brewfile"
    link_config "$backups/Access/swenv.zsh" "$HOME/.local/bin/swenv"
    link_config "$repo/ai/AGENTS.md" "$HOME/.claude/CLAUDE.md"
    link_config "$repo/ai/AGENTS.md" "$HOME/.copilot/copilot-instructions.md"
    link_config "$repo/ai/AGENTS.md" "$HOME/.gemini/GEMINI.md"
    link_config "$repo/ai/AGENTS.md" "$HOME/.config/opencode/AGENTS.md"
    # Codex prefers the override and loads one file; rtk owns ~/.codex/AGENTS.md.
    link_config "$repo/ai/AGENTS.md" "$HOME/.codex/AGENTS.override.md"
    link_config "$repo/ai/CONSTITUTION.md" "$HOME/CONSTITUTION.md"
    link_config "$HOME/.kube" "$HOME/kube_contexts"
}

ASDF_PLUGINS=(
    # Kubernetes
    "helm https://github.com/Antiarchitect/asdf-helm.git"
    "helm-docs https://github.com/sudermanjr/asdf-helm-docs.git"
    "istioctl https://github.com/virtualstaticvoid/asdf-istioctl.git"
    "krew https://github.com/bjw-s/asdf-krew.git"
    "kubent https://github.com/virtualstaticvoid/asdf-kubent.git"
    "kubeseal https://github.com/stefansedich/asdf-kubeseal.git"
    "kustomize https://github.com/Banno/asdf-kustomize.git"
    "minikube https://github.com/alvarobp/asdf-minikube.git"
    # Infrastructure as code
    "terraform https://github.com/Banno/asdf-hashicorp.git"
    "terraform-docs https://github.com/looztra/asdf-terraform-docs.git"
    # Development tools
    "firebase https://github.com/jthegedus/asdf-firebase.git"
    "github-cli https://github.com/bartlomiejdanek/asdf-github-cli.git"
    "ripgrep https://gitlab.com/wt0f/asdf-ripgrep.git"
    "yarn https://github.com/twuni/asdf-yarn.git"
)

plugins() {
    local name version item url installed
    if [[ $1 == install ]]; then
        installed=$(asdf plugin list)
    fi
    while read -r name version || [[ -n "$name" ]]; do
        [[ -n "$name" && "$name" != \#* ]] || continue
        [[ "$version" != system ]] || continue
        url=
        for item in "${ASDF_PLUGINS[@]}"; do
            if [[ ${item%% *} == "$name" ]]; then
                url=${item#* }
                break
            fi
        done
        [[ -n "$url" && -n "$version" ]] || die "Check asdf registration and pin for $name"
        if [[ $1 == install ]]; then
            if ! grep -Fxq "$name" <<< "$installed"; then
                asdf plugin add "$name" "$url" </dev/null
            fi
            asdf install "$name" "$version" </dev/null
        fi
    done < "$repo/asdf/.tool-versions"
}

# Executables, not formula names. Brew Bundle and asdf own their installation.
NVIM_MACOS=(cc make tar gzip unzip open pbcopy pbpaste zsh)
NVIM_BREW=(
    # Core
    curl git gtar jq node npm tree-sitter
    # Languages and formatters
    basedpyright-langserver dart flutter go gofmt goimports
    nvim ruff sql-formatter terraform-ls tofu tofu-ls
)
# Installed with `go install` (not Homebrew) into ~/go/bin.
NVIM_GOBIN=(gopls)
NVIM_ASDF=(helm rg terraform)
# Mason package:executable. ESLint and vtsls are workstation additions.
NVIM_MASON=(
    bash-language-server:bash-language-server
    css-lsp:vscode-css-language-server
    dockerfile-language-server:docker-langserver
    eslint-lsp:vscode-eslint-language-server
    helm-ls:helm_ls
    html-lsp:vscode-html-language-server
    json-lsp:vscode-json-language-server
    lua-language-server:lua-language-server
    marksman:marksman
    sqls:sqls
    vtsls:vtsls
    yaml-language-server:yaml-language-server
)

nvim_dependencies() {
    local phase=$1 tool entry missing=0
    local data="${XDG_DATA_HOME:-$HOME/.local/share}/nvim"
    [[ -f "$repo/nvim/install.lua" && -f "$repo/nvim/lua/config/bootstrap.lua" &&
       -f "$repo/nvim/lua/plugins/core.lua" && -f "$repo/nvim/lua/plugins/coding.lua" ]] ||
        die "Missing Neovim restore script or plugin specifications."
    for tool in "${NVIM_MACOS[@]}" "${NVIM_BREW[@]}" "${NVIM_GOBIN[@]}" "${NVIM_ASDF[@]}"; do
        if ! command -v "$tool" >/dev/null; then
            echo "Neovim: not on PATH: $tool"
            missing=1
        fi
    done
    if [[ $phase == inspect ]]; then
        [[ -f "$data/lazy/lazy.nvim/lua/lazy/init.lua" ]] || echo "Neovim: missing lazy.nvim"
        echo "Neovim: --apply restores plugins from nvim/lua/plugins/ and parsers from core.lua plus Python."
        for entry in "${NVIM_MASON[@]}"; do
            [[ -x "$data/mason/bin/${entry#*:}" ]] || echo "Neovim: missing Mason package: ${entry%:*}"
        done
        return 0
    fi

    [[ $missing == 0 ]] || die "Resolve missing Neovim commands before restoring plugins."
    nvim --headless -l "$repo/nvim/install.lua" "${NVIM_MASON[@]}"
}

keychain_report() {
    local service
    for service in "${KEYCHAIN_SERVICES[@]}"; do
        # Without -w or -g this prints no secret.
        security find-generic-password -a "$USER" -s "$service" >/dev/null 2>&1 ||
            echo "Keychain: missing item: $service (see docs/workstation.md)"
    done
}

sre_workstation() {
    if [[ -d "$sre/.git" ]]; then
        return 0
    elif [[ $1 == inspect ]]; then
        echo "Optional: sre-workstation is not cloned; --apply asks before cloning it."
        return 0
    elif [[ -e "$sre" ]]; then
        die "Conflicting destination: $sre"
    elif [[ ! -t 0 ]]; then
        echo "Skipping sre-workstation: no terminal to ask for confirmation."
        return 0
    fi
    local answer
    read -r -p "Clone your private sre-workstation repository to $sre? [y/N] " answer
    if [[ $answer == [yY] ]]; then
        git clone git@github.com:vmarlier/sre-workstation.git "$sre"
        # Its pre-commit hook needs gitleaks, which the Brewfile installs.
        git -C "$sre" config core.hooksPath .githooks
    fi
}

# Global agent skills installed via `npx skills add ... -g`. Sorted by repo, then skill.
AI_SKILLS=(
    "backnotprop/pstack how in-your-own-words recall reframe sharpen why"
    "mattpocock/skills grill-me grilling"
)

ai_skills() {
    local phase=$1 entry repo_spec skill missing
    local -a parts args
    for entry in "${AI_SKILLS[@]}"; do
        read -r -a parts <<< "$entry"
        repo_spec=${parts[0]}
        args=()
        missing=0
        for skill in "${parts[@]:1}"; do
            args+=(--skill "$skill")
            if [[ ! -d "$HOME/.agents/skills/$skill" ]]; then
                missing=1
                if [[ $phase == inspect ]]; then
                    echo "Would install global skill: $skill ($repo_spec)"
                fi
            fi
        done
        if [[ $phase == install && $missing == 1 ]]; then
            npx --yes skills add "$repo_spec" "${args[@]}" -g -y
        fi
    done
}

links inspect
plugins inspect
nvim_dependencies inspect
keychain_report
sre_workstation inspect
ai_skills inspect
file="$HOME/.env"
[[ ! -L "$file" && ( ! -e "$file" || -f "$file" ) ]] ||
    die "Expected a regular local file: ${file##*/}"
# Grouped by purpose, sorted within each group.
for tool in \
    asdf brew curl python3 starship uv \
    git \
    kubectl \
    claude codex copilot cswap opencode \
    orb; do
    command -v "$tool" >/dev/null || echo "Not on PATH: $tool"
done
for plugin in zsh-autosuggestions zsh-syntax-highlighting; do
    [[ -d "$custom/$plugin" ]] || echo "Would install Oh My Zsh plugin: $plugin"
done
for definition in Dockerfile compose.yaml container_main.py empty.json manage.py; do
    [[ -f "$repo/observability/$definition" ]] || die "Missing AgentTelemetry definition: $definition"
done
if command -v python3 >/dev/null; then
    python3 "$repo/observability/manage.py" check
else
    echo "AgentTelemetry: Python 3 is needed for the optional dashboard management helper."
fi
if [[ $mode == --check ]]; then
    echo "Preflight only. Review manual prerequisites and private access in docs/workstation.md."
    exit 0
fi

[[ ${NVIM_APPNAME:-nvim} == nvim && ${XDG_CONFIG_HOME:-$HOME/.config} == "$HOME/.config" ]] ||
    die "This install targets the default ~/.config/nvim profile."
xcode-select -p >/dev/null 2>&1 || die "Install the Xcode Command Line Tools first (xcode-select --install)."

if [[ ! -d "$backups" ]]; then
    [[ -f "$HOME/.ssh/github/id_ed25519" ]] || die "Configure GitHub SSH access first."
    git clone git@github.com:vmarlier/backups.git "$backups"
fi
[[ -f "$backups/Access/swenv.zsh" && -f "$backups/Access/swenv_completion.zsh" ]] ||
    die "Restore the private swenv script and completion first."

export PATH="/opt/homebrew/bin:/usr/local/bin:$HOME/.local/bin:$PATH"
if ! command -v brew >/dev/null; then
    installer=$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)
    /bin/bash -c "$installer"
fi
brew bundle --no-upgrade --file="$repo/brew/Brewfile"
# Clone only: the upstream installer creates a sample .zshrc even with --keep-zshrc on a new Mac.
if [[ ! -d "$HOME/.oh-my-zsh" ]]; then
    git clone --depth 1 https://github.com/ohmyzsh/ohmyzsh.git "$HOME/.oh-my-zsh"
fi
mkdir -p "$custom"
for plugin in zsh-autosuggestions zsh-syntax-highlighting; do
    if [[ ! -d "$custom/$plugin" ]]; then
        git clone --depth 1 "https://github.com/zsh-users/$plugin.git" "$custom/$plugin"
    fi
done

mkdir -p ~/.config ~/.kube ~/.aws ~/go ~/.local/bin ~/.claude ~/.copilot ~/Library/Fonts
if [[ ! -e "$HOME/.env" ]]; then
    (umask 077; set -C; cat "$repo/.env.tpl" > "$HOME/.env")
    echo "Fill in ~/.env manually."
fi
cp -n "$repo"/fonts/Fonts/*.ttf "$HOME/Library/Fonts/"
links install

cd "$HOME"
brew_prefix=$(brew --prefix)
export PATH="$brew_prefix/bin:${ASDF_DATA_DIR:-$HOME/.asdf}/shims:$PATH"
plugins install
export PATH="${GOBIN:-$HOME/go/bin}:$PATH"
command -v gopls >/dev/null || go install golang.org/x/tools/gopls@latest
nvim_dependencies install

if ! command -v claude >/dev/null; then
    curl -fsSL https://claude.ai/install.sh | bash
fi
if ! command -v antigravity >/dev/null; then
curl -fsSL https://antigravity.google/cli/install.sh | bash
fi
command -v cswap >/dev/null || uv tool install claude-swap
ai_skills install
sre_workstation install

echo -e "\n--- Manual Steps Required ---"
echo "Store missing secrets in the Keychain (security add-generic-password -U -a \"\$USER\" -s <service> -w); services and steps are in docs/workstation.md."
echo "Download manually: Arc, ITERM2, Rex, RECTANGLE, DisplayLink Manager, Find My, Jabra Direct, Logi Options+, NordVPN, pgAdmin4, Proton Drive, Proton Mail, Proton Authenticator, Proton Pass, qBittorrent, RayCast, Signal, Stocks, Yaak, What's app, Zoom, KeepingYouAwake, FlyCut, OpenUsage"
echo "Claude accounts: run 'cswap login' for Pleo (slot 1), then personal (slot 2); check with 'cswap list'."
echo "Review Settings, Finder sidebar, Dock settings, Widgets.."
echo "Review SSH configuration, remaining prerequisites and package ownership in docs/workstation.md."
printf 'Optional AgentTelemetry dashboard: python3 "%s/observability/manage.py" up (builds a container and reads local histories; see observability/README.md).\n' "$repo"
