KULALA_CORE_LICENSE_TOKEN=token_to_replace

# Secrets read from the macOS Keychain (service names documented in docs/workstation.md).
GRAFANA_TOKEN="$(security find-generic-password -a "$USER" -s grafana-token -w 2>/dev/null)"
ENV0_API_KEY="$(security find-generic-password -a "$USER" -s env0-api-key -w 2>/dev/null)"
ENV0_API_SECRET="$(security find-generic-password -a "$USER" -s env0-api-secret -w 2>/dev/null)"
INCIDENT_IO_READ_ONLY_TOKEN="$(security find-generic-password -a "$USER" -s incident-io-read-only-token -w 2>/dev/null)"
# Terraform credentials for env0; derived, so it must stay after the two ENV0 values.
if [ -n "$ENV0_API_KEY" ] && [ -n "$ENV0_API_SECRET" ]; then
  TF_TOKEN_api_env0_com="$(printf %s "$ENV0_API_KEY:$ENV0_API_SECRET" | base64)"
fi
