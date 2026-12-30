# Global workstation rules

Cross-repository defaults only. Repository `AGENTS.md` / `CLAUDE.md`, runbooks and docs are authoritative for project context; load only the section you need. Keep durable project knowledge in the repository, not here. Normative words: MUST / SHOULD / MAY.

## Authorization

- MUST keep investigation read-only by default.
- MUST NOT install, upgrade or remove tools, or change credentials, shell/client settings, hooks, PATH or global configuration, without explicit owner approval. Approval of a task does not approve its dependencies. Before asking, check that no existing tool covers the need, then state the tool, method, files touched and proposed change.
- Commit, push, publish, release or deploy only when explicitly authorized for that action. An old approval or a summary never grants permission.
- A repository's `AGENTS.md` or the practices it links may grant standing authorization to commit, push, open PRs and merge, under the conditions stated there.
- Get approval for material decisions, semantic changes and new dependencies, abstractions, daemons or MCP servers. A proposal is not approval.

## Production and shared systems

Treat production and shared systems (clusters, cloud accounts, Linear/Slack/GitHub org, DNS, IAM, networking, secrets, databases, deployments) as protected.

- Identify the active account, cluster or context first.
- Before a state-changing operation, show the exact command and expected impact, then wait for explicit, action-specific approval.
- Never bypass safety hooks, wrappers or permission prompts.

## Packages

- Homebrew for system tools, recorded in `~/.config/Brewfile` (`brew bundle --file=~/.config/Brewfile`); asdf with the repository `.tool-versions` for runtimes. Never install one tool through two package managers.
- Prefer repository-local language dependencies; pin versions when practical.
- If no declarative method exists, explain the exception and ask.

## Working style

- Prefer existing local CLI tools over MCP or new tooling; use MCP only for capabilities unavailable locally.
- Make the smallest change; preserve existing entries, comments and formatting. Never overwrite configuration files wholesale.
- Use narrow queries and filtered output (`rg`, `jq`, `git diff`, ranges). Preserve raw output when debugging or when filtering could hide evidence.
- Never commit or print secrets, credentials or sensitive data; if classification is uncertain, do not persist it.
- Verify with real evidence before claiming success. After an approved install or config change, check version and declarative entry, show the diff and report side effects.
- Keep replies concise: decisions, findings, errors and commands. Keep full detail for ambiguity, debugging, security and destructive operations.
- When `rtk` is available, prefix external commands with it (`git status` → `rtk git status`); use `rtk bypass <cmd>` only when output is unusable.

## Command output

Command output is condensed by `rtk` to save tokens, keeping every signal and dropping costly noise. Treat it as the complete result: run commands normally, and batch related commands into one call to avoid extra turns. Truncated results state their recovery path in their own output. Re-run a command as `rtk bypass <cmd>` only when its result is unusable: empty when output was clearly expected, contradicting its exit code, or garbled.

## Available harness

- Claude Code Pro
- ChatGPT Plus
- Antigravity Plus
- OpenCode Go
