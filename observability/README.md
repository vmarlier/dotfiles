# Local harness usage with AgentTelemetry

[AgentTelemetry](https://github.com/uttamdeb/agent-telemetry) replaces the
Grafana, OpenTelemetry Collector and VictoriaMetrics project. It reads saved
Claude Code, Codex, Copilot CLI, OpenCode and Antigravity histories and serves its own UI
at [http://127.0.0.1:3100](http://127.0.0.1:3100). Harness commands need no
wrappers, OTEL exports or shared-daemon changes.

**Owner-approved, 2026-12-20:** retire the former stack and integrate this
replacement as an optional OrbStack container. The source is pinned to
AgentTelemetry 2.4.0, commit `d487ec62d55744c825ca26a4773521e09ee187d7`, with
an archive checksum in the [Dockerfile](Dockerfile). The Python base image
is also pinned by digest. Python 3.14 reads
compressed Codex rollouts without an extra dependency. Updating the upstream
revision requires reviewing and changing the archive URL and checksum together.

## Start, stop and restore

Prerequisites: macOS, OrbStack running locally, Docker Compose with BuildKit,
and Python 3 for the small management helper. Homebrew already declares
OrbStack and Python; no native AgentTelemetry install or upstream clone is
needed. From this checkout:

```sh
python3 observability/manage.py check
python3 observability/manage.py up
python3 observability/manage.py status
```

`check` inspects source-path presence and public definitions only. It does
not call Docker or read histories or credentials. `up` downloads the Python
base image and checksum-pinned public source, builds the image as your UID/GID,
creates a dedicated network and ledger volume, and starts the dashboard. It
then reads the selected histories. Obtain approval before runtime checks or
real-history processing when an agent performs these operations.

The first parse may take a while. The health check allows three minutes for
startup. Parsing refreshes every 30 seconds; UI refresh follows upstream's
own controls. Open the dashboard in your browser after the container is
healthy. Its filters, usage semantics and estimated costs are upstream's UI.

```sh
python3 observability/manage.py stop  # retain container and ledger
python3 observability/manage.py up    # rebuild/recreate when needed, retain ledger
python3 observability/manage.py down  # remove container/network, retain ledger
```

The Compose project is `agent-telemetry`; the ledger is the named volume
`agent-telemetry_ledger`. Automatic restart is enabled after deployment.
`install.sh --check` calls the static preflight; `--apply` reports this manual
start command rather than processing histories during workstation bootstrap.
Use `manage.py` for runtime operations so source mounts and build identity
are generated consistently. The helper uses the local `orbstack` context
and ignores Compose environment files. It never prints resolved configuration.

## Source and data boundaries

[The helper](manage.py) mounts only existing source locations. Missing
sources are skipped without creating host directories. `--home PATH` allows
an explicit alternative source home, including disposable test fixtures.

| Harness | Read-only sources relative to that home |
| --- | --- |
| Claude Code | `.claude/projects` |
| Codex | `.codex/sessions`, `.codex/archived_sessions`, optional `.codex/session_index.jsonl` |
| Copilot CLI | `.copilot/session-state` |
| OpenCode | `.local/share/opencode` and legacy `.opencode`, only when they contain `opencode.db` |
| Antigravity | `.gemini/antigravity/conversations`, `.gemini/antigravity-ide/conversations`, `.gemini/antigravity-cli/conversations` |

OpenCode and Antigravity use directory mounts to keep their SQLite database,
WAL and SHM replacements visible. Antigravity mounts only each `conversations`
directory, never the `~/.gemini` roots that also hold logs, config, caches and
agent working files. Upstream reads the `.db` conversations only; legacy `.pb`
files are unsupported and counted, not parsed. Its `auth.json`, when present at container creation,
is hidden behind the public empty JSON file. Recreate the container after
adding/changing source locations or authentication-file presence. The
OpenCode directory also contains metadata beyond usage; it is broader than
the other history-only mounts. No whole home, Docker socket, shell environment,
Claude settings, Codex config/auth or Copilot config is mounted. Source
histories can themselves contain prompts, replies, project names and paths.

The ledger in `/data` contains private aggregates and retained history. Treat
it as durable user data: do not run `--rebuild`, delete the cache, remove its
volume or commit exports. Back up the volume before upstream changes; usage
whose original logs were deleted may exist only in this ledger. Raw source
histories remain on the host. Mutable application state is separate from the
read-only image; capabilities are dropped and the process is unprivileged.

The service has **no login**. Port 3100 is published only on host loopback;
its dedicated container network has no other services. The in-container
listener uses `0.0.0.0:3100` for Docker forwarding. Keep host and container
ports equal because upstream validates HTTP Host/Origin against its listener.
Do not enable OrbStack domain exposure, tunnels or LAN publication for it.
Other local users with access to loopback can reach the dashboard.

## Limits

- This is history-based usage, including prior sessions, rather than only
  opted-in new launches. Costs are estimates, not subscription invoices.
- Tool log availability and upstream parser support determine completeness.
  Upstream may show recorded, partial, estimated or unavailable usage.
- Copilot editor/VS Code enrichment, Claude Desktop and other harness sources
  are not mounted by this integration; Copilot CLI session-state is included.
- The [container launcher](container_main.py) adapts only OpenCode and
  Antigravity SQLite reads (Antigravity only while a non-empty WAL exists;
  otherwise upstream's own read-only reader runs). When upstream opens a
  database with a WAL, the launcher copies both to a
  private temporary directory, verifies their size/inode/mtime stayed stable,
  and opens the copy read-only. SQLite builds its own WAL index there. Source
  SHM files are never copied or written. An unstable snapshot fails visibly;
  upstream keeps the last valid ledger entry and retries on a later refresh.
  Copies are deleted when the connection closes. `/tmp` is a 1 GiB tmpfs,
  so a database plus WAL larger than that requires an explicit capacity change.
  This copy cost applies only when source signatures change. Parser and UI
  refresh intervals both contribute to visible update delay.
- Host project directories and harness executables are not available in the
  container. Native apps, account lookups, project inspection, process/server
  controls and source-file editing are outside this container integration.
- Outbound networking is available for upstream's explicit optional actions;
  ordinary history parsing requires no external service. Device sharing is
  not published. Source/image updates happen through the reviewed Dockerfile
  and `manage.py up`, not the upstream self-update UI.

## Migration and verification

**Added and verified live, 2026-12-30:** Antigravity as a fifth source. The
pinned 2.4.0 already parses it, so no upstream bump was needed. After a ledger
backup, `manage.py up` recreated the container on the existing volume. The
dashboard is healthy; diagnostics report all 38 Antigravity CLI conversations
read with no errors, including one with a live WAL, and the other sources are
unchanged with no parser errors. A synthetic fixture also checked the snapshot
adapter. Dashboard rendering and billing accuracy remain unchecked.

**Verified, 2026-12-20:** the owner approved isolated validation and live
cutover. The pinned image parsed synthetic histories for all four sources;
health, the dashboard page/API, read-only source mounts, the OpenCode auth
mask, live SQLite WAL updates and ledger recovery after restart passed.
Synthetic containers, network and ledger volume were removed. The native
SQLite reader missed the synthetic live update over a complete refresh
window; the snapshot adapter passed that same case. OrbStack did not publish
ports on an `internal` network, so deployment uses a dedicated bridge with
loopback-only publication.

The live replacement reports version 2.4.0 and is healthy. All four harnesses
are present in its parsed records, with no reported parser or ledger errors;
the dashboard page returns HTTP 200. Its root filesystem is read-only, the
process is unprivileged and restart policy is `unless-stopped`. Retired
`harness-usage` containers/network are gone; `harness-usage_metrics` remains.
The exact migration-owned local Codex OTEL table was removed, preserving
other settings and file mode. The former Grafana environment file is untouched.

Installer preflight, Bash/Zsh/Python syntax, local documentation links and
`git diff --check` passed. Browser rendering and every interactive upstream
feature were not exercised. This verifies ingestion and deployment, not
billing accuracy or every future log-schema change. Old verification results
for the retired stack remain available in Git history.
