# Neovim architecture

Start with the [workflow contracts](behaviour.md) for what a change might
affect. This page maps the implementation, not the owner's preferences.

**Documentation ownership:** [README.md](README.md) is a historical local
inventory. [The generator](lua/utils/readme.lua#L215-L226) can overwrite it
through the installed config path. Its [import](lua/utils/index.lua) is
commented out. Do not run it to discover the configuration or put durable
notes in its output. Keep architecture here and decisions in `behaviour.md`.

## Follow startup in order

1. [init.lua](init.lua) uses the [shared bootstrap](lua/config/bootstrap.lua)
   to clone lazy.nvim stable if absent and prepend its runtime path. It
   sets `,` as leader and disables external language providers.
   Disabling the Node provider is distinct from using Node-based tools.
2. [Utilities](lua/utils/index.lua) expose [autocommand groups](lua/utils/au.lua),
   path expansion and worktree helpers. [Configuration](lua/config/index.lua)
   loads [lazy.nvim](lua/config/lazy.lua) **before** [options and events](lua/config/options.lua),
   [mappings](lua/config/mappings.lua) and [filetype additions](lua/config/filetype.lua).
3. During lazy setup, lazy.nvim imports `lua/plugins/`. [Sonokai](lua/plugins/colorscheme.lua)
   and [Snacks](lua/plugins/snacks.lua) explicitly load early. [Core](lua/plugins/core.lua)
   combines project discovery, toolbox commands and eager Tree-sitter setup.
   [Motion](lua/plugins/motion.lua) uses `VeryLazy` and key triggers;
   [HTTP tools](lua/plugins/tools.lua) and [Helm enhancements](lua/plugins/coding.lua)
   use filetypes. A top-level `require()` in mappings can load a deferred
   module such as which-key or Toolbox earlier than its trigger suggests.
4. Back in `init.lua`, [iTerm title updates](lua/utils/tab_title.lua) are
   registered for `VimEnter` and `DirChanged`. The [native tabline](lua/utils/tabline.lua)
   is set after plugin setup; it is independent of the outer iTerm title.

## Trace a change across modules

| Starting point | Follow through |
| --- | --- |
| Directory or tab changed | Directory startup and dashboard selection share the [project helper](lua/utils/project.lua). The [tree](lua/plugins/navigation.lua) follows `DirChanged`; its `.` and Backspace root actions request global `:cd`. Check [worktree creation](lua/utils/worktree.lua), [statusline](lua/plugins/lualine.lua), title events and [shell hooks](../zsh/.tab_title.zsh) together. |
| Tab labels or alignment | [Tabline](lua/utils/tabline.lua) measures the current left tree and separator, then formats native `%nT` click regions. It uses theme highlights, optional devicons and visible windows, not the buffer list. Terminal names are allowlisted from `b:term_title`, which [Zsh](../zsh/.tab_title.zsh) or a program can change. `TermClose` marks exit. See the [tab contract](behaviour.md#tab-bar). |
| A key does the wrong thing | Check mode and buffer first. The central mappings use which-key, but options disable arrows, completion owns menu input, the tree installs local overrides and Snacks adds a terminal-local mapping on `TermOpen`. |
| A language behaves differently | Trace [filetype detection](lua/config/filetype.lua), [server activation](lua/plugins/coding.lua#L100-L136) and [completion](lua/plugins/coding.lua#L139-L204). See [language tools](#language-tools) before adding a server. |
| A file opens or saves differently | [Parser setup](lua/plugins/core.lua#L246-L341) resolves the parser language before highlighting, indentation and folding. [UI](lua/plugins/ui.lua) also configures folding and pairing. On write, check both Conform and the separate whitespace autocmd. |
| Indicators disagree | [Git integration](lua/plugins/git.lua) and diagnostics feed the statusline, which hides some data at narrower widths. The tree has separate Git and severity settings. [AI specs](lua/plugins/ai.lua) currently return an empty table despite command mappings. |

## Language tools

Neovim 0.12 merges shared completion and folding capabilities with
`nvim-lspconfig` defaults. Let servers keep their own attach hooks;
Neovim supplies LSP omnifunc when appropriate. Mason appends its binaries
to `PATH`. Mason-lspconfig provisions and enables managed servers, including
activation of manually installed extras. Native activation handles Dart,
available `gopls` and `terraform-ls`, and the Python and OpenTofu tools below.
The [Brewfile](../brew/Brewfile) supplies BasedPyright, Ruff and `tofu-ls`;
Neovim checks for their executables at startup rather than installing them.

The [statusline](lua/plugins/lualine.lua) refreshes on attach/detach. Its
`_uninitialized` filter is a Neovim 0.12 implementation detail; recheck it
on upgrades. For a missing client, check `:setlocal ft? bt?` and
`:checkhealth vim.lsp` in the affected buffer.

| Workflow | Source of assistance and limits |
| --- | --- |
| Go | `gopls` provides completion and analysis including Staticcheck. The [save chain](behaviour.md#formatting-and-save) also needs `goimports` and Go's `gofmt`. No separate golangci-lint job runs on save. |
| Markdown and Help | Marksman handles Markdown, including MDX mapped to Markdown. Native help uses `vimdoc`, command-line tag completion (`:help` then a prefix and Tab) and `Ctrl-X Ctrl-O` when editing help files, not a language server. |
| YAML, Flux and Helm | `yamlls` handles YAML; `helm_ls` uses `yaml-language-server` for charts. `NVIM_K8S_SCHEMAS=1 nvim` enables [Kubernetes associations](https://github.com/redhat-developer/yaml-language-server#kubernetes-schemas) for `*.k8s.{yaml,yml}`, `*.flux.{yaml,yml}` and `gotk-{sync,components}.yaml`, plus remote CRD lookup. Coverage depends on the server and catalog. Schema validation does not test Flux reconciliation. |
| Terraform and OpenTofu | [Filetype routing](lua/config/filetype.lua) selects both the server (`terraformls` or `tofu_ls`) and the corresponding `fmt` command. JSON variants retain JSON handling. |
| Python | BasedPyright handles types and completion, with Pyright as a fallback. `ruff server` supplies lint diagnostics and code actions. No Python formatter or automatic Ruff fixes are configured on save. The disabled Python *provider* does not disable external LSP servers. |

**Shared infrastructure files:** `.tofu` always selects OpenTofu. For `.tf`
and `.tfvars`, search upward from the file to the first directory containing
`.opentofu-version`, `.terraform-version` or `.git`. Select OpenTofu if that
directory contains `.opentofu-version`, otherwise Terraform (also the default
without markers). This is an editor heuristic, not a CLI rule. Both tools
read `.tf`; a sibling `.tofu` file does not change the selection. In a
dual-target module, [OpenTofu prefers a same-named `.tofu` file](https://opentofu.org/docs/language/files/#extension-precedence)
over its `.tf` counterpart.

The Kubernetes switch is not an offline mode. General YAML SchemaStore
defaults and project schema modelines can still request remote schemas.
For other filenames, a modeline can point to a local schema.

## Workstation restore

[install.sh](../install.sh) groups executable requirements by provider
(`NVIM_MACOS`, `NVIM_BREW`, `NVIM_GOBIN`, `NVIM_ASDF`) and names each `NVIM_MASON`
package and binary. Keep those checks aligned with [Brew](../brew/Brewfile),
[asdf](../asdf/.tool-versions) and [server selection](lua/plugins/coding.lua).
`rg` covers picker search without `fd`; Flutter supplies `dart`, Go supplies
`gofmt`, and the Command Line Tools provide the compiler and `make`. `gopls`
comes from `go install` in `~/go/bin`, not Homebrew.
Neither `shfmt` nor `lazygit` is installed by the bootstrap (no `lazygit` chord remains); `shfmt` would not
enable shell formatting on save anyway.

After the links and toolchains exist, `--apply` runs [install.lua](install.lua)
via `nvim -l`, not the interactive `init.lua`. It reads the [plugin specs](lua/plugins/),
lets lazy.nvim install missing plugins and run native builds, then loads
Mason and Tree-sitter. Mason restores missing servers, including the
workstation's ESLint and vtsls extras. The installer waits for the
[configured parsers](lua/plugins/core.lua) plus Python, then checks that
they load. It does not run `Lazy sync`, `TSUpdate` or the dashboard.

Additional filetypes can still install parsers on demand. Kulala can fetch
its backend and HTTP grammar on first use; licensing and project-specific
dependencies (such as ESLint rules and Python environments) remain separate.
Disabled AI plugins and language providers are not restore requirements.

## Verification boundaries

**Static:** follow imports, triggers, filetypes and callbacks; compare command
providers and external executables with the [workstation declarations](../docs/workstation.md).
The [ignore rules](../.gitignore) exclude `lazy-lock.json`. A fresh checkout
does not pin the plugin revisions in the snapshot. Record the actual versions
before attributing a regression to a particular plugin. A local lockfile
policy change needs a separate decision.

**Runtime requires separate approval.** Plain headless startup can clone
plugins, check for updates, run builds, request Mason packages and install
parsers at setup or on `FileType`. Project discovery also scans personal
paths. Agree on disposable HOME/XDG state, fixtures, existing dependencies,
network isolation and disabled installers before loading the config. Stop if
those controls are unavailable. A clean startup that skips this config is not
a test of it.

In an approved isolated run, inspect startup messages, loaded plugins, effective
filetype, attached clients and formatter availability. Use `:verbose nmap`,
`:verbose imap`, `:verbose tmap` and `:verbose autocmd BufWritePre` in the
affected buffers. Run the relevant [scenarios](behaviour.md) separately;
headless success cannot establish terminal key delivery or interactive focus.

For performance work, compare repeated `--startuptime` and lazy profile
measurements under the same versions and cache conditions. Separate empty
startup, opening a representative file and first use. Directory scans, early
imports, parser setup and statusline diagnostic queries are hypotheses, not
measured bottlenecks.

### Isolated run

On 2026-12-18, Neovim 0.12.2 ran headlessly on macOS with a temporary
HOME/XDG profile, synthetic files, existing plugins and parsers, and real
local language servers. The sandbox blocked network and writes outside
the fixture. The copied configuration disabled downloads, update checks,
registry refresh and YAML SchemaStore. Results are recorded with the
[behaviours](behaviour.md), not as a clean-install or interactive test.

Relevant revisions: nvim-tree `d0b8d652`, nvim-lspconfig `6b6f65de`,
nvim-treesitter `194492ac`, Conform `d016443b`, Mason `2a6940af`, nvim-cmp
`fe29aba4`. With netrw disabled, also hijacking it left `E216` in
`v:errmsg` while clearing a nonexistent `FileExplorer` group. Disabling
that redundant hook cleared the error on both file and directory startup.

Follow-up checks at `e0ea5f8` drove Neovim's terminal UI through a
pseudo-terminal (PTY) with real key sequences, `gopls`, an isolated shell
and disposable Git worktrees. Network access and installation were blocked.
This checks input received by Neovim, not the active iTerm2 profile.
Separately, headless Neovim used the checkout's YAML settings with
`yaml-language-server` 2.0.0, general SchemaStore disabled and synthetic
manifests. Only the opt-in check used remote schemas. No cluster was used.

## UI review proposals (not approved)

Keep Sonokai and existing tools. Compare these options with the current
appearance in both narrow and wide splits before deciding:

- Try consistent hover, diagnostic and completion borders. Neovim has
  [native border options](https://github.com/neovim/neovim/blob/v0.12.0/runtime/doc/options.txt);
  [nvim-cmp windows](https://github.com/hrsh7th/nvim-cmp/blob/main/doc/cmp.txt)
  can need separate styling. Borders cost space in small windows.
- The [statusline](lua/plugins/lualine.lua) hides Git counts below 120
  editor columns and diagnostics at 140 or fewer. Compare compact per-window
  indicators before considering a single global statusline, which loses
  per-split context.
- Keep iTerm2 unchanged unless glyphs, titles or Alt-Space fail in the active
  profile. Changing [minimum contrast](https://iterm2.com/documentation-preferences-profiles-colors.html)
  can alter the theme. The exported profile alone cannot establish a problem.
