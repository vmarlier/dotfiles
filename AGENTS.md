# Working on these dotfiles

This checkout describes a personal macOS workstation. Preserve the owner's
workflows, not necessarily the plugins that implement them. This file governs
repository work; [global workstation policy](ai/AGENTS.md) has a separate scope.
Do not install these project instructions globally.

## Read only what the task needs

- Resuming work: read the [handover checkpoint](docs/workstation.md#read-only-handover),
  then check `git status --short --branch`, the current revision and relevant
  diffs, including untracked work. Confirm scope before continuing.
- Installation, package ownership, shell or machine boundaries:
  [workstation map](docs/workstation.md#what-owns-what). Follow its
  [Brew-first rule](docs/workstation.md#package-ownership) for overlaps.
- Editor changes: start with the affected [behaviour](nvim/behaviour.md),
  then trace its [implementation and checks](nvim/architecture.md).
- Proxy operations: [LiteLLM runbook](litellm/README.md). Local metrics:
  [harness usage](observability/README.md). Synthetic checks and real
  telemetry require separate approval.
- Keep small or manual areas in the workstation map. Add a local runbook
  only for a distinct workflow; link it from the map and
  [human entry point](README.md) instead of repeating instructions.

## Change boundaries

- Check Git status first. Preserve unrelated edits, comments and formatting.
  Treat linked files as live configuration. Do not stage, commit or push
  without explicit authorization.
- Stay in the approved scope. Get owner approval for workflow, keymap,
  architecture or dependency ownership changes. A candidate is not permission
  to change behaviour. Do not bundle cleanup with documentation or refactoring.
- For any new Neovim feature or command that might use AI, follow the
  [owner's UI requirement](nvim/behaviour.md#terminal-and-ai).
- Keep investigation static by default. Obtain separate approval before
  runtime checks, installs, updates, bootstrap, link changes or destructive
  actions. Describe commands, affected paths, side effects and cleanup first.
- Never source shell files to inspect them. Do not read, print or commit
  credentials, local environment values, keys, private backups or service
  state. Document roles, not machine-specific values.

## Change and finish

Trace the active source and its load order. Identify the intended outcome,
affected contracts and regression risks. Make the smallest approved change
using existing conventions. Keep tool declarations in their owning manifest;
keep editor changes in the appropriate `config`, `plugins` or `utils` module.

Review the scoped diff, including new files. Check links and source references
for documentation; for configuration, run only applicable authorized checks.
Never equate a static reading or successful startup with a working interactive
workflow.

## Keep the installer in step

`install.sh` must always restore a working workstation. Any change that adds,
renames or removes a linked file, package, runtime, plugin, secret or
Keychain item, optional repository, or manual prerequisite must update
`install.sh` (links, checks, `--apply` steps and final manual-step notes) and
[the workstation map](docs/workstation.md) in the same change. Validate with
`bash -n install.sh` and, once authorized, `bash install.sh --check`. State
what you could not verify. Optional private repositories, such as
`sre-workstation`, stay behind an explicit Y/N prompt. Keep every tool list
(`brew/Brewfile`, `asdf/.tool-versions`, the arrays in `install.sh`) grouped by
purpose (core, Git, languages, Neovim, Kubernetes, cloud and IaC, AI, apps) and
sorted within each group.

## Neovim releases

The owner manages Neovim releases. Write commit bodies with changelog context:
the workflow affected, what changed and any shortcut or migration notes.
Permission to commit and push does not by itself authorize a release.

When the owner requests a release, check GitHub's latest published release
and remote tags, not just local tags. Review the Neovim changes since that
release, exclude unrelated local edits, and publish the approved `main`
commit under a new `vX.Y.Z` tag with the same release title. Summarize
user-visible changes, caveats and a **Full Changelog** comparison link.
Verify the published release and tag point to the intended commit.

## Leave a recoverable checkpoint

Record a decision, constraint, material finding or verification result in its
owning document as it becomes known, within the authorized scope. Separate
observations, proposals, approvals and verified results. Keep temporary
execution details in session state, not in project notes.

At milestones or before interruption, refresh the handover checkpoint if
status changed: scope, progress, blockers, verification limits and next safe
action. Link to decisions rather than copying them. Reconcile conflicting
notes, recollection and checkout state against source and Git history. Do
not reopen approved decisions without new evidence.
