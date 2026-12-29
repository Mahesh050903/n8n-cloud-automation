# Official stable n8n image hosted on GitHub Container Registry (GHCR).
# Using ghcr.io avoids Docker Hub / docker.n8n.io anonymous 429 rate limits on shared cloud builders like Render.
# Tip: For strict reproducibility in production, pin a specific version tag
# (e.g., ghcr.io/n8n-io/n8n:2.x.x) instead of :latest.
FROM ghcr.io/n8n-io/n8n:latest

# Safe runtime defaults (overridden by Render Blueprint, docker-compose, or .env)
ENV N8N_LISTEN_ADDRESS="0.0.0.0" \
    N8N_PORT="5678" \
    N8N_ENFORCE_SETTINGS_FILE_PERMISSIONS="true" \
    N8N_DIAGNOSTICS_ENABLED="false" \
    GENERIC_TIMEZONE="Asia/Kolkata" \
    TZ="Asia/Kolkata"

# Local Docker listens on 5678; Render injects PORT (typically 10000).
EXPOSE 5678

# Run as the non-root user provided by the official image.
USER node

# Keep tini as PID 1 and delegate to the official /docker-entrypoint.sh after
# mapping Render's runtime env vars only when explicit n8n vars are unset:
# - PORT -> N8N_PORT
# - RENDER_EXTERNAL_HOSTNAME -> N8N_HOST
# - RENDER_EXTERNAL_URL -> N8N_WEBHOOK_URL & N8N_EDITOR_BASE_URL (with trailing slash)
ENTRYPOINT ["tini", "--", "/bin/sh", "-c", "export N8N_PORT=\"${PORT:-${N8N_PORT:-5678}}\"; if [ -z \"${N8N_HOST:-}\" ] && [ -n \"${RENDER_EXTERNAL_HOSTNAME:-}\" ]; then export N8N_HOST=\"$RENDER_EXTERNAL_HOSTNAME\"; fi; if [ -z \"${N8N_WEBHOOK_URL:-}\" ] && [ -z \"${WEBHOOK_URL:-}\" ] && [ -n \"${RENDER_EXTERNAL_URL:-}\" ]; then export N8N_WEBHOOK_URL=\"${RENDER_EXTERNAL_URL%/}/\"; fi; if [ -z \"${N8N_EDITOR_BASE_URL:-}\" ] && [ -n \"${RENDER_EXTERNAL_URL:-}\" ]; then export N8N_EDITOR_BASE_URL=\"${RENDER_EXTERNAL_URL%/}/\"; fi; exec /docker-entrypoint.sh \"$@\"", "--"]
CMD ["start"]
