# dotfiles

Personal macOS workstation configuration for Zsh, Starship, iTerm2 and
Neovim, with development tools managed through Homebrew and asdf.

## Find your way

- [Workstation layout, maintenance risks and handover](docs/workstation.md)
- [Neovim architecture](nvim/architecture.md) and [editing workflows](nvim/behaviour.md)
- [asdf version file](asdf/README.md) and [LiteLLM proxy runbook](litellm/README.md)
- [Repository instructions for agents](AGENTS.md)

## Workstation bootstrap

Review [install.sh](install.sh) and the [workstation map](docs/workstation.md)
first. This is a personal setup, not a portable or read-only command. It
expects Git, network access, a pre-existing GitHub SSH key, access to a private
backups repository and sudo privileges. It pulls repositories, runs remote
installers, installs tools, replaces links and initializes local files.
The command below executes the current remote `main`, not this checkout.

```sh
bash -c "$(curl -fsSL https://raw.githubusercontent.com/vmarlier/dotfiles/main/install.sh)"
```

## Neovim

Targets Neovim 0.12.0 or newer. The configuration uses `nvim-treesitter`
for parser management and indentation alongside native Tree-sitter APIs.
Parser installation requires the `tree-sitter` CLI. Starting the editor can
download plugins, parsers and language servers, even in headless mode.
