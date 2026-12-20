# Neovim behavioural baseline

Use this page to review changes by outcome, not by plugin. See
[architecture](architecture.md) for load order and verification boundaries.

**Evidence:** configuration observations are static unless marked verified.
The 2026-12-18 checks used [isolated Neovim fixtures](architecture.md#isolated-run).
Only the PTY checks exercised the terminal UI. Further runtime checks require
separate authorization and disposable fixtures.

**Intent:** only statements marked **Owner-approved** are requirements.
Preserve other workflows pending review. Record decisions and dates beside
the relevant contract. Neither upstream defaults nor a successful check
establish intent.

## Projects and worktrees

### Select a working context

- **Owner-approved (2026-12-18):** keep the full project index as the welcome
  page. Accept a directory argument as a project, not just a file or empty
  startup. Reopening the dashboard should overlay the active workspace,
  not delete buffers. Keep Neovim's working directory aligned with project
  selection and explicit tree root changes.
- **Owner-approved (2026-12-18):** keep the file explorer on the left.
  See [tab bar alignment](#tab-bar).
- **Implemented:** [starter items](lua/plugins/core.lua#L8-L135)
  retain the curated entries and refresh the repository and `worktree__*`
  groups. [Open Dashboard](lua/plugins/core.lua#L238-L241) uses the same
  starter in a [floating window](lua/utils/project.lua). Esc or Ctrl-C
  dismisses the overlay. Selection changes the global directory and opens
  or focuses the tree instead of toggling it. [Navigation](lua/plugins/navigation.lua)
  handles a single directory argument and limits lone-tree auto-quit to
  window closure, not initial entry.
- **Verified:** a relative directory containing a space opened with the tree
  visible and the correct working directory. Calling the overlay's Esc
  callback returned to a modified buffer. Selecting another fixture project
  preserved the draft; `.`, Backspace and `:cd` synchronized tree and directory.
- **Scope:** `:pwd` is the editor directory, not the parent shell or an
  existing terminal job. The implementation retains global scope; tab-local
  projects and automatic tracking of external directory renames are not assumed.
- **Check:** start with no argument, a file, `nvim .`, and a relative project
  directory containing spaces. Compare the full list at startup and in
  `Space p` → `Open Dashboard`. Cancel with a modified buffer, split and
  terminal open; verify the layout, contents, job and `:pwd` survive. Select
  another project with the tree both open and closed. Compare `:pwd`, tree
  root and [iTerm title](lua/utils/tab_title.lua) after selection, `.` on a
  child directory, Backspace, and `:cd` back. Expanding a node alone should
  not change directory. Check last-editor close with and without unsaved work.

### Create and retire a worktree

- **Candidate:** create a named sibling context on a new branch and switch
  only on success. Cancel or failure should leave the current context intact.
- **Owner-approved (2026-12-18):** keep bulk cleanup, preview targets and
  skip dirty worktrees. Use an interactive picker to review the operation.
- **Observed:** [Toolbox](lua/plugins/core.lua#L161-L180) calls the
  [Git helper](lua/utils/worktree.lua). It uses the current directory name,
  not a discovered repository root, to form `worktree__repo__purpose`.
- **Implemented:** `Space p` opens Toolbox. Choose
  `Worktrees purge` to inspect the Git repository at Neovim's working
  directory (`:pwd`), not all projects on the dashboard. The Snacks picker
  shows the main worktree and non-context names as protected. If no targets
  qualify, Enter closes the list without removing anything. Mark with Tab or Ctrl-A,
  then Enter to review eligible paths (current row if nothing is marked).
  Confirmation defaults to Cancel. The helper compares Git records and
  rechecks status before non-forced removal. It excludes the current context,
  locked or unavailable trees, modified editor buffers and unknown status.
  Git status includes untracked files, **not ignored files**; those may be
  lost on removal. Branches are not deleted.
- **Verified (PTY):** Enter closed a main-only picker. In a disposable
  repository, default cancellation, single selection with spaces and bulk
  removal preserved branches, protected rows and a target dirtied after
  preview. Protected cases included main, other names, current, locked,
  modified, staged, untracked and unsaved buffers.
- **Unresolved:** creation below the repository root and valid purpose names.
  **Check:** in a throwaway repository test creation, cancellation and duplicate
  branches. Check a main-only repository and unrelated worktree names first.
  For cleanup, mix clean, staged, untracked, locked and current trees;
  include a path with spaces and a modified buffer. Cancel, then try a subset
  and bulk selection. Change a clean target after preview and verify it stays.
  Check partial failures and untouched branches. Never test on real worktrees.

## Navigation and keys

- **Candidate:** keep window movement, buffer cycling, tab switching and
  symbol jumps distinct. Explicit jumps should not take over ordinary search.
- **Observed:** [normal mappings](lua/config/mappings.lua) use Space for
  windows, tree and toolbox; Tab for pickers, symbols and tools; comma for
  buffers, tabs and splits. `Tab p` opens a general picker, not an explicit
  file search. [Motion](lua/plugins/motion.lua) assigns `s`/`S` in normal,
  visual and operator-pending modes without enabling search or character
  interception. [Tree attachment](lua/plugins/navigation.lua#L1-L16) adds
  Backspace, `.` and `?` over inherited defaults.
- **Owner-approved (2026-12-18):** open and focus the tree with `<Left>` and
  close it with `<Right>` in normal mode, like the Copilot CLI agents pane.
  `Space e` is removed; the arrows replace it and cursor movement in normal
  mode only (`h`/`l` are unaffected). **Check:** from an editor and from the
  tree, press `<Left>` and `<Right>` with the tree open and closed, in a split,
  and in a terminal buffer; confirm focus returns to the editor after closing.
- **Unresolved:** which exact chords are essential and whether file search
  should include hidden or ignored files. **Check:** use two buffers in two
  tabs and a split; move focus, cycle each independently, pick a symbol and
  compare `/`, `f` and explicit jumps inside and outside the tree.

### Tab bar

- **Owner-approved (2026-12-18):** keep real tabs, align the bar above the
  editor beside the left Explorer, and show file or terminal context without
  changing [tab navigation](lua/config/mappings.lua#L68-L71).
- **Implemented:** the [renderer](lua/utils/tabline.lua) leaves single-tab
  visibility unchanged. Each numbered label represents a tab page. A second
  visible file appears if it fits; `+N` counts other distinct visible files,
  not the tree, floats, repeated splits or hidden buffers. `✎` marks changes.
  Narrow layouts keep the current tab in view.
- **Terminal:** `●` means the terminal has not reported exit, `×` means it
  has. A recognized title is a hint, not proof of what process is running
  or whether it is busy. Unrecognized titles show `Terminal`, never the
  full title or arguments. No assistant is started or queried.
- **Evidence:** synthetic LuaJIT fixtures exercised layout, escaping and
  terminal state, not Neovim events or mouse delivery. **Check:** resize and
  close the tree, focus a split then open the dashboard, edit a file, and
  compare duplicate and distinct splits. Try `,k`, `,l`, tab clicks and a
  terminal that exits. Check narrow screens and names containing `%`.

## Terminal and AI

- **Owner-approved (2026-12-18):** every new Neovim feature or command that
  might use AI must go through the Snacks / Lazy UI, for example a picker.
  Review the entry point even if AI is optional. This is not approval to
  enable plugins, run an assistant or transmit content.
- **Candidate:** offer a quick bottom shell and a dedicated terminal tab.
  Leave terminal input without ending the process. Make CLI assistants
  usable without requiring editor integrations.
- **Observed:** [Tab t and Tab T](lua/config/mappings.lua#L49-L56) toggle
  a bottom split and create a tab with a native terminal respectively.
  [TermOpen](lua/config/options.lua#L25-L32) requests insert mode and hides
  numbers and signs. [Alt+Space](lua/plugins/snacks.lua#L125-L134) calls
  `stopinsert` in each terminal buffer. Commit `3b1a90d` records a move to
  terminal AI. [AI plugins](lua/plugins/ai.lua) are inactive and no AI chords
  remain (owner removed the Copilot and Claude Code groups, 2026-12-18). The
  buffer picker moved from `Tab b` to `,B`; `Tab l K` was a duplicate of
  `Tab l t`. [Shell aliases](../zsh/.zsh_aliases.zshrc)
  retain `claud` as a shorthand for native `claude`; harness commands no
  longer use telemetry wrappers.
- **Verified (PTY):** `Tab t` reopened the same shell job. `Tab T` started
  a distinct job that survived `,k` and `,l`. Both accepted Alt-Space
  (Escape followed by Space) to leave input. The native shell exited cleanly.
- **Unresolved:** terminal-only versus optional editor AI, and whether old
  chords are reserved. **Check:** in iTerm with an isolated shell, exercise
  both layouts, leave input, return and confirm the same job is alive.
  Inspect command registration without starting assistants or sending data.

## Language assistance

- **Owner-approved (2026-12-18):** default to Terraform for unmarked `.tf`
  files shared by Terraform and OpenTofu. Keep server selection and formatting
  consistent. See [filetype routing](architecture.md#language-tools) for
  how explicitly marked OpenTofu projects are distinguished.
- **Candidate:** complete symbols and paths, expand snippets, and let Tab
  traverse a visible menu without stealing its normal fallback. Make errors
  conspicuous while keeping other diagnostics accessible on demand.
- **Observed:** [completion and LSP](lua/plugins/coding.lua#L100-L204)
  configure native snippet expansion, Tab/Shift-Tab cycling, arrow selection
  and Enter replacement with selection enabled. [Options](lua/config/options.lua)
  also disable insert arrows, turn off virtual text, restrict signs and
  underlines to errors and open a non-focusing float on idle. [Mappings](lua/config/mappings.lua#L22-L35)
  distinguish current-buffer and unfiltered diagnostic lists. No separate
  lint runner is declared; see [language tools](architecture.md#language-tools).
  The statusline marks initializing clients with `...`, lists ready clients
  for the current buffer and omits empty diagnostic counts.
- **Verified:** Go, Markdown/MDX, YAML, Helm and Python fixtures attached
  their expected servers. BasedPyright completed `str.upper` and reported a
  type error; Ruff flagged an unused import. Help used `vimdoc` and a native
  omnifunc without an LSP client. `gopls` returned document symbols across two modules,
  a split and a standalone file.
- **Verified (PTY):** in a Go completion menu, Tab/Shift-Tab and Down/Up
  moved the selection. Enter accepted the selected item or the first item
  with no selection. Tab indented outside the menu. Path completion and
  native snippet expansion both worked.
- **Verified (remote schemas):** with `NVIM_K8S_SCHEMAS=1`, `yamlls` flagged
  invalid booleans in Flux v1 `GitRepository` (`spec.suspend`) and
  `Kustomization` (`spec.prune`) and cleared both after correction.
  `*.flux.yaml`, `*.flux.yml` and `gotk-sync.yaml` matched; `plain.yaml`
  did not. With the switch off none produced those schema errors.
- **Non-issue (owner confirmed, 2026-12-18):** `No results for LSP` meant
  the lookup found no match for the keyword under the cursor. An empty
  result does not indicate a missing client or require reattachment.
- **Check:** with an attached Go server compare menu visible/hidden,
  snippet and path completion. Use errors and warnings in two files to
  distinguish inline, idle, buffer and wider diagnostic views. Check a broken
  Markdown link, a Helm template versus ordinary YAML, and a Python type
  error alongside an unused import. Test Flux schema lookup only with
  approval for network access.

## Formatting and save

- **Candidate:** apply predictable language-specific edits on save. A second
  save should be stable; whitespace cleanup should preserve cursor and search.
- **Observed:** [formatting](lua/plugins/coding.lua#L206-L233) requests LSP
  first, then `goimports` and `gofmt` for Go; LSP-first for Lua/JSON; and
  dedicated Terraform, OpenTofu, Dart and SQL formatters. Variable files
  use the corresponding CLI's `fmt`; the save timeout is 2 seconds.
  `shfmt` has options but no shell entry. A separate
  [cleanup function](lua/config/options.lua#L167-L173) trims trailing spaces
  for selected extensions including shell and YAML, not every file.
- **Verified:** unmarked `.tf` and `.tfvars` used Terraform; `.tofu` and
  OpenTofu-marked fixtures used OpenTofu. A nested `.terraform-version`
  switched back. Each attached only its expected server. Go, Terraform,
  OpenTofu and YAML whitespace fixtures changed on first write and were
  stable on the second.
- **Unresolved:** additional format-on-save languages and what a missing or
  slow formatter should do. **Check:** inspect `:set ft?`, `:ConformInfo` and
  write hooks; compare first and second saves of Go, `.tfvars` with and
  without `.opentofu-version`, `.tofu`,
  YAML, shell and an untargeted file. Check imports, whitespace, cursor,
  search register and missing-tool feedback separately.

## Highlighting, indentation and folds

- **Candidate:** maintain language-aware highlighting and folds without
  overriding useful language-specific indentation. Keep fold controls usable
  when parser and language-server support differ.
- **Observed:** [parser logic](lua/plugins/core.lua#L246-L341) skips special
  buffers, chooses indent folding for React filetypes and excludes Python,
  HTML, YAML and Markdown from its indent expression. Parser aliases apply
  to compound YAML types, Terraform variables and OpenTofu. Existing parsers
  work independently of the install CLI. [Options](lua/config/options.lua)
  set two-space exceptions; [filetype rules](lua/config/filetype.lua)
  map MDX to Markdown and River to HCL. [Folding UI](lua/plugins/ui.lua#L10-L74), LSP folding
  capabilities and `zM`/`zR` mappings also participate.
- **Unresolved:** which indentation exceptions and initial folds matter;
  effective provider when several apply. **Check:** compare Go, TSX, YAML,
  Helm, MDX and River buffers for detected type, parser, indentation, initial
  folds and close/open-all behaviour without fetching missing parsers.

## Git integration

- **Candidate:** see branch and edit context while working, inspect changes
  without switching projects and keep repository-changing actions explicit.
- **Observed:** [Git plugins](lua/plugins/git.lua) supply an editor command
  and change signs. [Statusline](lua/plugins/lualine.lua#L85-L111) uses
  branch and change data, hiding counts below 120 columns. The tree disables
  Git decoration. [Git mappings](lua/config/mappings.lua#L39-L42) also request
  browser actions; `lazygit` is no longer declared in the
  [Brewfile](../brew/Brewfile) and its `Tab g l` chord was removed (owner,
  2026-12-18). [Toolbox](lua/plugins/core.lua#L182-L203) offers a
  branch-labelled stash, which changes the working tree.
- **Unresolved:** essential Git entry points versus optional external tools.
  **Check:** inspect a modified fixture on a branch, at narrow and wide
  widths and outside Git. Check command availability without opening a
  browser, stashing changes or contacting a remote.

## Owner review

Review outcomes first. Accepting a candidate does not authorize a code change.
Leave undecided exceptions open rather than assuming current behaviour is right.

1. **Keyboard and tools:** identify indispensable navigation and terminal
   chords, whether CLI-first AI is the enduring choice, and which Git or AI
   shortcuts should remain available.
2. **Editing:** identify languages that must format on save, expected failure
   handling, and any essential completion, diagnostic or folding exceptions.
