# dotfiles

Personal macOS workstation configuration for Zsh, Starship, iTerm2 and
Neovim, with development tools managed through Homebrew and asdf.

## Find your way

- [Workstation layout, maintenance risks and handover](docs/workstation.md)
- [Neovim architecture](nvim/architecture.md) and [editing workflows](nvim/behaviour.md)
- [asdf version file](asdf/README.md) and [LiteLLM proxy runbook](litellm/README.md)
- [Optional local harness usage dashboard](observability/README.md)
- [Repository instructions for agents](AGENTS.md)

## Workstation bootstrap

Install the Xcode Command Line Tools (`xcode-select --install`) and set up
private GitHub access first. Use Git to clone once on a new Mac. For an existing checkout, skip the clone
and review local changes first. Work from the revision you intend to restore,
not a remote script piped to Bash.

```sh
git clone https://github.com/vmarlier/dotfiles.git "$HOME/Git/$USER/dotfiles"
cd "$HOME/Git/$USER/dotfiles"
bash install.sh --check
```

The default is **check only**. Read [install.sh](install.sh) and the
[restore constraints](docs/workstation.md#restore-review) before considering
`bash install.sh --apply`. Apply can clone private backups, execute remote
installers, request administrator access, install tools and create local
files and links. It also runs the [Neovim restore](nvim/architecture.md#workstation-restore)
headlessly. It does not start the proxy or dashboard.

## Neovim

Targets Neovim 0.12.0 or newer. The configuration uses `nvim-treesitter`
for parser management and indentation alongside native Tree-sitter APIs.
Parser installation requires the `tree-sitter` CLI (0.26.1+). Starting the editor can
download plugins, parsers and language servers, even in headless mode.
