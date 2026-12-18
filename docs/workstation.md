# Workstation map

These are declarations in the checkout, not an inventory of a running Mac.
The [bootstrap](../install.sh) assumes a personal `~/Git/$USER/` layout,
macOS fonts and Homebrew. It handles two Homebrew prefixes, but some shell
paths assume Apple Silicon and a specific account. No Linux bootstrap is
documented.

## What owns what

| Boundary | Source and deployment |
| --- | --- |
| Linked from this checkout | The installer links [Neovim](../nvim/init.lua) as a directory under `~/.config`, the [Zsh entry point](../zsh/.zshrc), exports and aliases under home, [Starship](../zsh/starship.toml) and the [Brewfile](../brew/Brewfile) under `~/.config`, [asdf defaults](../asdf/README.md) under home and [LiteLLM](../litellm/README.md) at `~/.litellm`. A checkout edit may affect the next session without reinstalling. |
| Copied or manual | Fonts are copied into the user Library. The installer lists manual SSH and desktop setup; it does not deploy the tracked Git settings or iTerm2 profile. The exported profile is not evidence of active terminal settings. |
| External | A separate private checkout supplies `swenv` and completion. Local Kubernetes state, service credentials and installed tool data are not repository inputs for an audit. |
| Local only | The installer copies the environment template once to `~/.env` and generates missing proxy keys. Real values stay off Git. The [proxy runbook](../litellm/README.md) owns OrbStack, authentication and recovery. |

### Shell to editor

[Zsh startup](../zsh/.zshrc) loads [exports](../zsh/.zsh_export.zshrc) and
[aliases](../zsh/.zsh_aliases.zshrc), Oh My Zsh, completions, local proxy
settings, Starship and [title hooks](../zsh/.tab_title.zsh). `EDITOR` and
`vim` select Neovim. The hooks distinguish an idle prompt from a running
command and can include Kubernetes context. [Neovim](../nvim/architecture.md)
writes its own directory title. The tracked Powerlevel10k file is not sourced
by this startup path; that is not authorization to remove it.

## Maintenance decisions still open

The [global policy](../ai/CLAUDE.md) prefers Homebrew for system utilities
and apps, asdf for supported runtimes and one manager per tool. The current
declarations do not consistently implement that policy.

| Confirmed in source | Before any change |
| --- | --- |
| [Installer link block](../install.sh#L64-L77) points both home-level agent files at `~/Git/$USER/ai/CLAUDE.md`, outside the cloned `dotfiles/` path. | Confirm which global source is intentional. Do not substitute the repository `AGENTS.md` or infer that live links are broken. |
| Brew and asdf both declare tools including Neovim, Go, Node, jq and Starship. Brew and pipx both request `aws-sso-util`. | Confirm the intended manager and, with permission, actual executable resolution. A declaration does not prove installation or precedence. |
| [asdf registrations](../install.sh#L99-L135) omit pinned `kubeseal`, `k9s` and `minikube`; `postgres` is registered without a pin. The installer installs the npm Neovim provider while the editor disables it. | Establish clean-machine requirements before changing manifests. Do not assume an unused provider or a failed install. |
| Zsh names `zsh-autosuggestions`, `zsh-syntax-highlighting` and the `tokview` wrapper without explicit provisioning in this installer. | Check whether these are manual prerequisites before proposing new dependencies. |

Editor-specific risks, including plugin reproducibility, live in the
[architecture map](../nvim/architecture.md); worktree safety and conflicting
interfaces live with their [behavioural contracts](../nvim/behaviour.md).

## Read-only handover

**Readiness checkpoint, 2026-12-18.** The owner accepted the dashboard
workflow and requested a larger overlay for the `v1.8.0` release. Follow the
[release rules](../AGENTS.md#neovim-releases) for future publications.

- **Approved:** documentation, [project switching](../nvim/behaviour.md#select-a-working-context),
  the [cleanup change](../nvim/behaviour.md#create-and-retire-a-worktree)
  and the [AI UI rule](../nvim/behaviour.md#terminal-and-ai). Keep global
  policy separate and durable editor notes outside the snapshot. Use Markdown and
  Git history. Revisit OpenSpec for significant multi-stage changes; defer
  skills, custom tooling and CI until repeated work justifies them.
- **Evidence:** static source tracing, Lua parsing and documentation link checks.
  The owner reported an empty cleanup notification. The picker now includes
  protected rows; the main-only path still needs interactive confirmation.
  Runtime checks, actual worktree removal and other maintenance fixes require
  separate approval.
- **Next:** review the [UI options](../nvim/architecture.md#ui-review-proposals-not-approved)
  with the owner before styling changes. Directory startup, overlay dismissal
  and tree root synchronization have not been independently exercised. Keep
  the [remaining workflow decisions](../nvim/behaviour.md#owner-review) separate.

For a handover, start at [AGENTS.md](../AGENTS.md) with no prior chat.
Identify local edits, trace one linked setting and one editor workflow to
source, explain its risks and evidence, then name the smallest safe next
step. This should require neither home-directory inspection nor startup.
