FROM python:3.14-slim@sha256:03d49e06b761277805c529646a538515c22d7b1e2240fc62b704b0e027a2ae2e

# AgentTelemetry 2.4.0. Review both pins together when updating upstream.
ADD --checksum=sha256:14f8ac5521d9880a85e72290b55b25ccd9ffa574300cc84a38bbeb3683c27df8 https://codeload.github.com/uttamdeb/agent-telemetry/tar.gz/d487ec62d55744c825ca26a4773521e09ee187d7 /tmp/source.tar.gz
ARG APP_UID=501
ARG APP_GID=20
RUN mkdir -p /app /data /home/agent/.claude /home/agent/.codex /home/agent/.copilot /home/agent/.gemini /home/agent/.local/share \
    && tar -xzf /tmp/source.tar.gz --strip-components=1 -C /app \
    && rm /tmp/source.tar.gz \
    && (getent group "$APP_GID" >/dev/null || groupadd --gid "$APP_GID" agent) \
    && useradd --uid "$APP_UID" --gid "$APP_GID" --home-dir /home/agent --no-create-home agent \
    && chown -R "$APP_UID:$APP_GID" /data /home/agent
ENV HOME=/home/agent PYTHONDONTWRITEBYTECODE=1 PYTHONUNBUFFERED=1 \
    XDG_STATE_HOME=/data/state AGENT_TELEMETRY_VERSION=2.4.0
COPY container_main.py /app/container_main.py
WORKDIR /app
USER agent
# Match the published port: upstream validates Host/Origin against its listener.
CMD ["python", "container_main.py", "--host", "0.0.0.0", "--port", "3100", "--interval", "30", "--data-dir", "/data"]
