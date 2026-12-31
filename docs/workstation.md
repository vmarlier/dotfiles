# Workstation map

This is the ownership map, not an inventory of a running Mac.
The [bootstrap](../install.sh) assumes a personal `~/Git/$USER/` layout,
macOS fonts and Homebrew. It checks two Homebrew prefixes, but some shell
paths assume Apple Silicon and a specific account. No Linux bootstrap is
documented.

## What owns what

| Boundary | Source and deployment |
| --- | --- |
| Linked from this checkout | The installer links [Neovim](../nvim/init.lua) as a directory under `~/.config`, the [Zsh entry point](../zsh/.zshrc), exports and aliases under home, [Starship](../zsh/starship.toml) and the [Brewfile](../brew/Brewfile) under `~/.config`, [asdf defaults](../asdf/README.md) under home. A checkout edit may affect the next session without reinstalling. |
| Instructions | [AGENTS.md](../AGENTS.md) is for the checkout. The installer links the single [global workstation policy](../ai/AGENTS.md) to every harness's global file: `~/.claude/CLAUDE.md`, `~/.copilot/copilot-instructions.md`, `~/.gemini/GEMINI.md` (Gemini reads `AGENTS.md` only with a `context.fileName` setting), `~/.config/opencode/AGENTS.md` and `~/.codex/AGENTS.override.md` (Codex loads the override first and only one file, so rtk's own `~/.codex/AGENTS.md` and `RTK.md` stay untouched); edit only the source. It also links [CONSTITUTION.md](../ai/CONSTITUTION.md) to `~/CONSTITUTION.md`. A pre-existing regular file at a destination must be moved aside manually. It leaves `~/AGENTS.md` alone. |
| AI skills | `install.sh --apply` installs missing default global skills listed in `AI_SKILLS` into `~/.agents/skills/` via `npx --yes skills add ... -g -y` (`backnotprop/pstack` and `mattpocock/skills`). `--check` reports missing global skill directories without hitting the network. |
| Git and SSH | [Git settings](../git/.gitconfig) and [SSH config](../ssh/config) are manual references, not installer targets. Review identity, URL rewriting and host-specific paths locally. Do not copy credentials, keys or personal values into documentation. |
| Terminal and fonts | [Font files](../fonts/Fonts/) are copied without replacing existing files in `~/Library/Fonts`. [iTerm2 profiles](../iterm2/Profiles.json) and [colors](../iterm2/Colors.itermcolors) are manual exports. Check the active profile separately before proposing changes. |
| External | A separate private checkout supplies `swenv` and completion. Local Kubernetes state, service credentials and installed tool data are not repository inputs for an audit. |
| Optional | `install.sh --apply` asks Y/N (default N, skipped without a terminal) before cloning the private `sre-workstation` repository next to this checkout and enabling its `.githooks` pre-commit hook (needs `gitleaks`, from the Brewfile). `--check` reports whether it is present and which Keychain items are missing, without reading secrets. |
| Local only | The installer copies the [environment template](../.env.tpl) once to `~/.env`. Real values stay off Git. |
| Optional | [AgentTelemetry](../observability/README.md) is a pinned, optional OrbStack container with its own UI on loopback port 3100. Read-only harness histories feed a private persistent ledger. The bootstrap checks definitions/source-path presence and prints the separate start command; it never starts history processing. |

### Shell to editor

[Zsh startup](../zsh/.zshrc) loads [exports](../zsh/.zsh_export.zshrc) and
[aliases](../zsh/.zsh_aliases.zshrc), Oh My Zsh, completions,
Starship and [title hooks](../zsh/.tab_title.zsh). `EDITOR` and
`vim` select Neovim. The hooks distinguish an idle prompt from a running
command and can include Kubernetes context. [Neovim](../nvim/architecture.md)
writes its own directory title. The tracked Powerlevel10k file is not sourced
by this startup path; that is not authorization to remove it.

### Secrets in the Keychain

[Exports](../zsh/.zsh_export.zshrc) source `~/.env` with `set -a`, so every
variable in it is exported. The [template](../.env.tpl) keeps values out of
Git by reading them from the macOS Keychain
(`security find-generic-password -a "$USER" -s <service> -w`). A missing item
yields an empty variable, and `TF_TOKEN_api_env0_com` is only set when both
env0 values exist. `GITHUB_PERSONAL_ACCESS_TOKEN` follows the same pattern
directly in exports (service `github-pat`).

| Variable | Keychain service |
| --- | --- |
| `GRAFANA_TOKEN` | `grafana-token` |
| `ENV0_API_KEY` | `env0-api-key` |
| `ENV0_API_SECRET` | `env0-api-secret` |
| `INCIDENT_IO_READ_ONLY_TOKEN` | `incident-io-read-only-token` |
| `TF_TOKEN_api_env0_com` | derived from the two env0 values (base64 of `key:secret`) |
| `GITHUB_PERSONAL_ACCESS_TOKEN` | `github-pat` |

Store or rotate a value without putting it in shell history; the command
prompts for the secret:

```sh
security add-generic-password -U -a "$USER" -s grafana-token -w
```

Use the same command with another service name for each secret. Check that an
item exists without printing it: `security find-generic-password -a "$USER" -s grafana-token >/dev/null && echo ok`.
The installer copies the template only when `~/.env` is missing, so on an
existing machine append the new block from the template to `~/.env` by hand
and open a new shell. To add a secret, add its line to the template, add a
row above and store its Keychain item.

### Claude accounts

`claude-pleo` and `claude-perso` ([aliases](../zsh/.zsh_aliases.zshrc)) launch
Claude Code in the current terminal with `cswap run 1` and `cswap run 2`;
arguments are passed to `claude`. `cswap` comes from the `claude-swap` package,
installed as a uv tool. Accounts are local state: on a new Mac run
`cswap login` for Pleo, then for the personal account, and confirm with
`cswap list` that they are in slots 1 and 2 (`cswap move` reorders them).

### Package ownership

**Owner decision, 2026-12-18:** Homebrew first where workstation declarations
overlap. The [Brewfile](../brew/Brewfile) owns those tools, including `k9s`,
and declares both Codex and OrbStack as casks. [asdf defaults](../asdf/README.md)
retain other pins and let existing shims pass through to the system tool.
Project-specific pins still take precedence. No software is removed by this
change. Changing linked defaults can switch versions immediately.

When reviewing ownership, compare executable names as well as package names
(`golang`/`go`, `nodejs`/`node`, `flux2`/`flux`, `kubectl`/`kubernetes-cli`).
Check both the Brew binary and the path after shims. An installed shim alone
proves neither the selected version nor a working command. For new defaults,
avoid duplicate installations and keep [global policy](../ai/AGENTS.md)
separate from this repository's restore decisions.

## Restore review

The [checkout-first bootstrap](../README.md#workstation-bootstrap) defaults
to `--check`. It inspects
link destinations, local file types, asdf registration coverage, command
availability, lazy.nvim, Mason binaries, global AI skill directories and shell plugin directories. It
does not inventory every plugin or parser. It stops on a conflict; missing
commands are advisory. It does not run Neovim or package managers, source files, read
secret values, test private access or predict remote install success.

`--apply` requires the Xcode Command Line Tools and the default
`~/.config/nvim` profile. It uses the current checkout **including unstaged manifests**. It
doesn't pull either repository. A missing private checkout requires the
expected SSH key and GitHub access. Apply runs Brew Bundle without requested
upgrades, clones missing Oh My Zsh and its two external plugins, creates links and
local files, copies missing fonts and installs the remaining asdf pins
from home with the Brew prefix first. The [Neovim restore](../nvim/architecture.md#workstation-restore)
then checks required commands, downloads and builds missing plugins, and
installs language servers and parsers. This writes Neovim data, caches,
state and the local ignored plugin lockfile. It installs native Claude if absent,
installs [cswap](#claude-accounts) with uv if absent and
installs missing global skills from `AI_SKILLS` via `npx --yes skills add ... -g -y`. It no longer provisions the disabled Neovim Node
provider or asks pipx for a second `aws-sso-util`. No existing tools are
uninstalled. Failure stops the script but does not roll back prior steps.

**Restore evidence (2026-12-18):** ShellCheck passed. An offline OrbStack
container with Bash 3.2 rejected Linux, then simulated macOS in a disposable
home. Default and explicit checks left the fixture unchanged. A clean apply,
repeat and recovery after injected failures covered all 11 links, asdf pin
registration, private file modes, preserved files and the 12 Mason arguments.
Conflicts and missing prerequisites stopped the run. macOS tools, downloads,
package managers and Neovim were stubbed; this does not validate actual
installs, native builds or editor startup. The owner deferred a real restore
until a workstation actually needs rebuilding; no separate rehearsal is planned.

The source still assumes a particular account in Zsh paths. On another
account review those paths, private completion, SSH, Git settings, iTerm2
profile, local secrets and desktop apps separately. Do not source Zsh as
a test: startup writes global Git configuration.

Check the exact revision and local Brewfile changes before restoring another
machine. The Brewfile declares [Copilot CLI as a cask](https://formulae.brew.sh/cask/copilot-cli).
Declaring OpenSpec as a workstation tool does not adopt it for this repository.

Editor-specific risks, including plugin reproducibility, live in the
[architecture map](../nvim/architecture.md); worktree safety and conflicting
interfaces live with their [behavioural contracts](../nvim/behaviour.md).

## Read-only handover

**Readiness checkpoint.** [v1.15.0](https://github.com/vmarlier/dotfiles/releases/tag/v1.15.0)
is the pre-migration release baseline (`git rev-list -n1 v1.15.0` gives its commit). Since v1.12.0: one global instruction source
(`ai/AGENTS.md`) linked for Claude Code, Copilot CLI, Gemini, OpenCode and Codex, Keychain-backed
secrets in `.env.tpl`, an optional Y/N `sre-workstation` clone in `install.sh`,
grouped and sorted tool lists, Left/Right arrows for the tree, and `lazygit`,
`shfmt` and the `Tab g l` chord removed (`gopls` now via `go install`). The
owner confirmed the arrow keys work and `bash install.sh --check` passed as a
dry run; `--apply` and the `sre-workstation` clone prompt were not run. Follow the
[release rules](../AGENTS.md#neovim-releases) for future publications.

- **Approved:** documentation, [project switching](../nvim/behaviour.md#select-a-working-context),
  the [cleanup change](../nvim/behaviour.md#create-and-retire-a-worktree)
  and the [AI UI rule](../nvim/behaviour.md#terminal-and-ai). Keep global
  policy separate and durable editor notes outside the snapshot. Use Markdown and
  Git history. Revisit OpenSpec for significant multi-stage changes; defer
  skills, custom tooling and CI until repeated work justifies them.
- **Evidence:** the [isolated checks](../nvim/architecture.md#isolated-run)
  covered interactive completion, terminal keys, the worktree picker
  (including main-only) and opt-in Flux schema resolution. Further runtime
  checks and real worktree removal require separate approval.
- **Workstation:** [Brew-first ownership](#package-ownership) is reflected
  in the manifests. [Restore](#restore-review) now includes Neovim.
  Dependency declarations and simulated shell flow were checked, not a
  real clean-Mac installation.
- **Observability:** owner-approved replacement on 2026-12-20: retire
  Grafana/Collector/VictoriaMetrics, remove shell OTEL/lifecycle wrappers and
  the migration-owned local Codex telemetry table, and use the pinned
  [AgentTelemetry container](../observability/README.md). Existing unrelated
  edits and tool declarations are preserved. The [approved synthetic validation
  and live cutover](../observability/README.md#migration-and-verification) passed.
  The replacement is healthy on loopback port 3100, with all four real history
  sources and no reported parser/ledger errors. The tested OpenCode SQLite
  snapshot reader preserves read-only host access and live WAL updates.
  Antigravity was added as a fifth source on 2026-12-30 (read-only
  `conversations` mounts, snapshot reader for live WALs) and is live: all 38
  CLI conversations parse with no errors; the ledger volume was retained.
  Former containers/network are gone; keep the old metrics volume and private
  Grafana environment file until explicit deletion approval. Local Codex OTEL
  settings from this migration were removed without changing other settings.
  Open a new terminal for the plain harness commands. Next safe action: use
  the replacement UI; browser rendering and every interactive upstream feature
  remain unverified. See the [source boundaries and limits](../observability/README.md#source-and-data-boundaries).
- **Editor:** the [isolated run](../nvim/architecture.md#isolated-run)
  verified project switching, server attachment, the [approved Terraform
  default](../nvim/behaviour.md#language-assistance) and repeat saves on
  fixtures. The redundant netrw hook was disabled. The owner-approved
  BasedPyright, Ruff and `tofu-ls` were installed via Homebrew.
  The reported [empty LSP lookup](../nvim/behaviour.md#language-assistance)
  was expected, not an attachment failure.
- **Next:** keep [remaining workflow decisions](../nvim/behaviour.md#owner-review)
  separate from verification. A real client pilot requires a policy review
  and separate approval.

For a handover, start at [AGENTS.md](../AGENTS.md) with no prior chat.
Identify local edits, trace one linked setting and one editor workflow to
source, explain its risks and evidence, then name the smallest safe next
step. This should require neither home-directory inspection nor startup.
