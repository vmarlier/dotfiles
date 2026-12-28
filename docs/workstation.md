# Workstation map

This is the ownership map, not an inventory of a running Mac.
The [bootstrap](../install.sh) assumes a personal `~/Git/$USER/` layout,
macOS fonts and Homebrew. It checks two Homebrew prefixes, but some shell
paths assume Apple Silicon and a specific account. No Linux bootstrap is
documented.

## What owns what

| Boundary | Source and deployment |
| --- | --- |
| Linked from this checkout | The installer links [Neovim](../nvim/init.lua) as a directory under `~/.config`, the [Rex config](../rex/init.lua) and [dashboard](../rex/dashboard.lua) as two files in `~/.config/rex` (Rex keeps its own `ssh_config` there), the [Zsh entry point](../zsh/.zshrc), exports and aliases under home, [Starship](../zsh/starship.toml) and the [Brewfile](../brew/Brewfile) under `~/.config`, [asdf defaults](../asdf/README.md) under home. A checkout edit may affect the next session without reinstalling. |
| Instructions | [AGENTS.md](../AGENTS.md) is for the checkout. The installer links the single [global workstation policy](../ai/AGENTS.md) to `~/.claude/CLAUDE.md` and `~/.copilot/copilot-instructions.md`; edit only the source. A pre-existing regular file at either destination must be moved aside manually. It leaves `~/AGENTS.md` and `~/.codex/AGENTS.md` alone. |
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

### Rex dashboard

[Rex](https://www.superlogical.com/rex/docs/customize/actions) is the layer
above the editor. [`rex/dashboard.lua`](../rex/dashboard.lua) replaces the
Neovim starter as the project switcher: one Rex session per project, labelled
with the project name.

- **Candidate (owner request, 2026-12-28):** `dashboard` is a palette picker over the same project list as the old starter (vmarlier,
  Side, Pleo repositories, `worktree__*`, Tools). Choosing a project switches to
  its session or creates one with a Shell tab; `● open` marks projects with a
  session. A top row opens the tool picker. Switching between existing
  sessions stays with Rex's own `Cmd+K`; the dashboard only adds the curated
  project list on top of it.
- `Cmd+Shift+L` runs `launch`: pick a shell, Claude Code, Copilot CLI, OpenCode
  or Neovim, then a placement (new tab, split right, split below) in the
  focused terminal's directory. `Ctrl+Cmd+T`, `Ctrl+Cmd+R` and `Ctrl+Cmd+D`
  open a shell as a tab, right split or lower split without the pickers. Edit
  `tools` and `static_projects` in the Lua file to change the lists.
- **Verified (CLI only):** `rex config check` loads both files; the action
  created a session with the right working directory; tabs and splits (right,
  below) opened with the requested programs resolved on `PATH`. The pickers and
  key bindings in the app were confirmed by the owner for the first version;
  the placement picker and quick keys are unverified. Rex palettes are the
  only UI available: Rex has no custom GUI block type. The Neovim dashboard is
  unchanged pending review.
- **Restore:** the installer links both files. Move an existing regular
  `~/.config/rex/init.lua` aside first (its content is the tracked
  `rex/init.lua`), then run `rex config reload`.

#### Switcher (`Cmd+Shift+O`)

The `switch` action in [`rex/dashboard.lua`](../rex/dashboard.lua) is a Rex
palette, the curated counterpart of `Cmd+K` (which stays untouched): every tab
of every open session (current session first, `● here`/`● active` marks the
active tab). Choosing a tab goes straight to it. Below the tabs, each tool (shell, Claude Code, Copilot, OpenCode, Neovim) is listed as a pane to the right, a pane below or a new tab, opened in the working directory of the pane you came from (the `launch` logic). Projects are not listed:
start or open a project session from the rexdash TUI (`Cmd+Shift+P`). It reads other sessions through `rex session inspect` run
with `rex.exec`, because Lua session APIs only reach the attached session.
Verified from the CLI: the action loads and the inspect parsing; the palette
itself is unverified.

#### rexdash (Go TUI)

[`rex-dashboard/`](../rex-dashboard) is a full-screen bubbletea dashboard that
drives Rex through its CLI (`rex ls`, `rex new`, `rex window new`, `rex kill`).
`Cmd+Shift+P` (`dashboard_tui`) opens it in a focused floating layer over the
current window; pressing it again closes the layer. The TUI quits after it
opens a project. The old palette stays available as `launch`.

- Project list, scan rules and tools live in
  [`rex-dashboard/projects.toml`](../rex-dashboard/projects.toml), linked to
  `~/.config/rexdash/projects.toml` (override with `$REXDASH_CONFIG`).
- Projects view keys: `Up`/`Down` or `j`/`k` move, `g` `g` / `G` jump to top /
  bottom, `Enter` open or create the project session, `s`/`c`/`p`/`o`/`n` open
  a tool tab (shell, Claude Code, Copilot, OpenCode, Neovim), `x` then `y`
  close the session, `r` refresh, `Tab` switch view, `q`/`Esc` quit.
  Management: `a` add a project (name, path, section; appended to
  `projects.toml`), `R` rename it (and its session), `X` remove it from the
  list. Only projects listed in `projects.toml` can be changed, not scanned
  ones.
- Windows view (`Tab` from projects): lists every open
  session with its windows, the current session first (`Enter` goes to the
  window, same movement keys), and opens a tool as a pane next to the pane you
  came from: the tool key splits right, `Shift`+key splits below, in that pane's working directory like `Cmd+D`. The action
  passes that pane and the starting view to the TUI as `REXDASH_ANCHOR` and
  `REXDASH_VIEW`, so this view needs the Rex key binds. Management: `a` add a
  tab to the highlighted session, `A` create a session (name, directory), `r`/`R`
  rename the tab/session, `x`/`X` close the tab/session (with confirmation).
- **Build:** the installer builds `~/.local/bin/rexdash` with Go
  (`cd rex-dashboard && go build -o ~/.local/bin/rexdash .`).
- **Manual prerequisite:** switching to another session from the TUI needs Rex
  Settings > General > Remote Control. Without it the session is still created
  and the TUI shows a hint; switch with `Cmd+K`.
- **Verified:** `go vet`, `go test`, and in a temporary Rex session the
  `dashboard_tui` action opened and closed the focused float and the
  list rendered and navigated, `g g`/`G` and the windows view listed
  every session's windows and a split pane opened from it. Unverified: focus after opening a project, agent tool tabs from the TUI, session switching with
  Remote Control on, and a clean-machine install.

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
availability, lazy.nvim, Mason binaries and shell plugin directories. It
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
requests `lat.md` via npm. It no longer provisions the disabled Neovim Node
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
(`ai/AGENTS.md`) linked for Claude Code and Copilot CLI, Keychain-backed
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
