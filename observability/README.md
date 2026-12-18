# Local harness usage

For Claude or Codex alone, start with the existing `tokview` workflow.
This optional OrbStack project compares **new, opted-in Claude Code and
Copilot CLI runs** without changing their model routing or importing history.
It is separate from [LiteLLM](../litellm/README.md). No Codex or Gemini
adapter yet. Token categories differ; these are not subscription balances,
Copilot credits or billable totals.

## Architecture and confidentiality

- [Compose](compose.yaml) publishes Grafana on `127.0.0.1:3100` and OTLP/HTTP
  on `127.0.0.1:4318`. No host mounts of home, logs or credentials. Only
  the metrics database has a persistent volume (14-day retention target).
  Grafana uses a [provisioned source](datasource.yaml) and a read-only
  [home dashboard](usage.json); UI changes are disposable.
- The [collector](collector.yaml) separates the clients from storage.
  It discards traces, has no log pipeline and forwards only selected
  cumulative usage counters, with model, type and a random per-launch
  `run` label. Removing that label would mix concurrent counters. The
  dashboard uses VictoriaMetrics' `increase_pure` per series before summing.
- **Privacy boundary:** Claude may still send email or other identifiers
  to the local collector. Copilot can send trace metadata. Filtering before
  storage is not the same as preventing transmission. Do not enable if
  local processing is unacceptable. Use only on a trusted Mac: ingestion
  is unauthenticated, containers can reach each other and OrbStack can
  expose container domains independently of Docker's published ports.
- **Public checkout:** [Git ignores new files by default](../.gitignore)
  in this directory except the runbook, Compose definition, collector
  configuration, datasource and dashboard definition.
  Never commit exports, logs, volumes, populated `.env` files or credentials.
  Avoid printing rendered Compose configuration with a real password.

## Pilot evidence

On 2026-12-18 the owner approved synthetic data only. A separate OrbStack
Compose project with temporary in-memory storage loaded the Grafana home
dashboard. Its five queries returned 60 Claude and 30 Copilot output tokens,
$0.25 simulated Claude cost and matching interval counts across two runs.
Private test labels, an unrelated metric, a malformed run ID and a delta
sample did not reach the results. The pilot was stopped. This does not verify
real client exports, UI rendering, long-term retention or billing accuracy.

A second isolated pre-release run followed Grafana's home redirect and
queried all five targets from the served dashboard. Synthetic output counts
of 42 and 30 and a simulated cost of $0.25 matched. The pilot used temporary
storage and was removed before deployment.

## Privacy check

On 2026-12-18 an isolated copy of the collector and VictoriaMetrics used
temporary storage and separate loopback ports. Three synthetic cumulative
series survived. Exported data labels were limited to `run`, `model` and
`type`. Test markers for email, user, host, repository, prompt, scope and
exemplars were absent from the exported series and test service logs. The
collector accepted a synthetic trace for discard and had no logs endpoint.
The test project was removed. No real client session was used.

**Limit:** this verifies filtering on the tested inputs, not anonymity.
Custom `model` and `type` values survived verbatim. Never use internal project
or customer names as model aliases. The collector receives data before
filtering. [Claude Code](https://code.claude.com/docs/en/monitoring-usage)
includes a persistent `user.id` and, when available, `user.email` even with
session and account IDs disabled. Copilot CLI can send trace metadata.

Before a real pilot, confirm the effective destination and headers in the
actual launching shell and any managed policies. Check Claude's `/status`
for an organization-selected destination. In Copilot CLI check for a file
exporter, `telemetry.captureContent`, individual `telemetry.capture.*`
overrides (including identity) and organization policy; the environment
variable alone does not guarantee redaction. Do not export if the destination
or content settings cannot be confirmed. The synthetic check did not verify
client policies, error-path logging or OrbStack domain access.

A follow-up on 2026-12-18 confirmed Grafana health, anonymous dashboard
rejection and loopback port publication. A disposable stack with separate
ports and temporary storage returned the expected results for all five
queries across two synthetic runs. Five series retained only `run`, `model`
and `type` as data labels. No samples were sent to persistent storage.

## Local deployment

The `harness-usage` project runs separately from the synthetic pilot. From
this directory, use its private Compose environment file outside Git. On
a new machine create `~/.config/harness-usage/grafana.env` with mode `0600`
in a private directory and set `HARNESS_GRAFANA_PASSWORD` to a unique random
password. Docker administrators can see container environment variables.
Do not print resolved Compose configuration or commit the file.

```sh
unset HARNESS_GRAFANA_PASSWORD
docker --context orbstack compose --env-file "$HOME/.config/harness-usage/grafana.env" -p harness-usage up -d
docker --context orbstack compose --env-file "$HOME/.config/harness-usage/grafana.env" -p harness-usage ps
```

Open [Grafana](http://127.0.0.1:3100) as `admin`. On macOS, copy the
password without printing it with
`cut -d= -f2- "$HOME/.config/harness-usage/grafana.env" | tr -d '\n' | pbcopy`.
Use `stop` in place of `ps` to stop the stack without removing data. Run
`up -d` again to resume. Deployment alone does not enable client exports.
Do not use the pilot on the same ports while this stack is running.

## Repeat a synthetic check

Obtain approval before starting. Starting the project downloads three
images and creates containers, a network and a volume. Use a local OrbStack
Docker context, not a remote daemon. From this directory in Zsh, supply a
unique, temporary Grafana admin password (visible to Docker administrators):

```zsh
read -rs 'HARNESS_GRAFANA_PASSWORD?Local Grafana password: '
export HARNESS_GRAFANA_PASSWORD
docker --context orbstack compose --env-file /dev/null -p harness-usage-pilot up -d
docker --context orbstack compose --env-file /dev/null -p harness-usage-pilot ps
```

Open [Grafana](http://127.0.0.1:3100) as `admin`. Check the home dashboard
and send one synthetic cumulative sample, not a real session:

```sh
curl -fsS http://127.0.0.1:4318/v1/metrics -H 'Content-Type: application/json' -d "{
  \"resourceMetrics\":[{\"resource\":{\"attributes\":[
    {\"key\":\"run\",\"value\":{\"stringValue\":\"$(uuidgen)\"}},
    {\"key\":\"test.private\",\"value\":{\"stringValue\":\"discard-me\"}}
  ]},\"scopeMetrics\":[{\"metrics\":[{
    \"name\":\"claude_code.token.usage\",\"sum\":{
      \"aggregationTemporality\":2,\"isMonotonic\":true,\"dataPoints\":[{
        \"timeUnixNano\":\"$(date +%s)000000000\",\"asInt\":\"42\",
        \"attributes\":[{\"key\":\"type\",\"value\":{\"stringValue\":\"output\"}},
          {\"key\":\"model\",\"value\":{\"stringValue\":\"synthetic\"}},
          {\"key\":\"test.private\",\"value\":{\"stringValue\":\"discard-me\"}}]
      }]
    }
  }]}]}]
}"
```

Expect 42 synthetic output tokens. Inspect `claude_code_token_usage` in
Explore: only `run`, `model` and `type` should remain as data labels.
Repeat with `gen_ai.client.inference.usage.output_tokens` for Copilot and
an unrelated metric name to verify rejection. Check counter increments
and concurrent runs before trusting totals. Synthetic runs remain visible
until expiry. Stop without deleting data:

```sh
docker --context orbstack compose --env-file /dev/null -p harness-usage-pilot down
unset HARNESS_GRAFANA_PASSWORD
```

## Real usage requires separate approval

Review existing telemetry settings, headers, endpoints, content capture and
managed overrides first. An empty shell environment does not rule out managed
exports. **Stop if a policy supplies an endpoint or authentication headers.**
Do not redirect those headers to a local collector or override an existing
exporter. Check Copilot's `telemetry.headersProvider` as well as static headers.
Examples are per process, **not** global exports or shell startup edits:

```sh
env CLAUDE_CODE_ENABLE_TELEMETRY=1 OTEL_METRICS_EXPORTER=otlp \
  OTEL_LOGS_EXPORTER=none OTEL_TRACES_EXPORTER=none \
  OTEL_METRICS_INCLUDE_ACCOUNT_UUID=false OTEL_METRICS_INCLUDE_SESSION_ID=false \
  OTEL_METRICS_INCLUDE_REPOSITORY=false OTEL_RESOURCE_INCLUDE_HOST=false \
  OTEL_EXPORTER_OTLP_METRICS_ENDPOINT=http://127.0.0.1:4318/v1/metrics \
  OTEL_EXPORTER_OTLP_METRICS_PROTOCOL=http/protobuf \
  OTEL_EXPORTER_OTLP_METRICS_TEMPORALITY_PREFERENCE=cumulative \
  OTEL_RESOURCE_ATTRIBUTES="run=$(uuidgen)" tokview wrap claude

env COPILOT_OTEL_ENABLED=true COPILOT_OTEL_EXPORTER_TYPE=otlp-http \
  OTEL_INSTRUMENTATION_GENAI_CAPTURE_CONTENT=NO_CONTENT \
  OTEL_EXPORTER_OTLP_ENDPOINT=http://127.0.0.1:4318 \
  OTEL_EXPORTER_OTLP_PROTOCOL=http/protobuf \
  OTEL_RESOURCE_ATTRIBUTES="run=$(uuidgen)" copilot
```

Compare one known session per harness with its own usage report. Check
short sessions and final flush, model labels and cache breakdown. Missing
data is not zero usage. See [Claude metrics](https://code.claude.com/docs/en/monitoring-usage),
the installed Copilot CLI monitoring guide and
[VictoriaMetrics OTLP ingestion](https://docs.victoriametrics.com/victoriametrics/integrations/opentelemetry/).
