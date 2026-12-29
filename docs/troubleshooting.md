# Troubleshooting Guide

Common issues when running n8n locally with Docker Compose or on Render Free.

---

## 1. Container Crashes / Out of Memory (OOM) on Render Free
- **Symptom:** Deploy succeeds briefly, then service returns `502 Bad Gateway` and restarts with `Ran out of memory (used over 512MB)` (or exit `134` JS heap OOM if `--max-old-space-size` is too low).
- **Cause:** Render Free provides **512 MB RAM / 0.15 CPU**. On n8n 3.7.x, the main Node.js process alone needs >256 MB V8 heap just to boot, and an internal JS task runner child process pushes total RSS over 512 MB.
- **Fixes:**
  - Set `NODE_OPTIONS=--max-old-space-size=352` (do **not** go down to `256` on n8n 3.x).
  - Set `N8N_RUNNERS_MODE=external` (with a random `N8N_RUNNERS_AUTH_TOKEN`) to stop spawning the in-container runner child process. *(Tradeoff: standalone `Code` nodes need an external runner sidecar; standard nodes and `{{ ... }}` expressions continue to work.)*
  - Disable optional overhead: `N8N_COMMUNITY_PACKAGES_ENABLED=false`, `N8N_VERSION_NOTIFICATIONS_ENABLED=false`, `N8N_HIRING_BANNER_ENABLED=false`, `N8N_DEFAULT_BINARY_DATA_MODE=filesystem`.
  - Keep `EXECUTIONS_DATA_PRUNE=true` and `EXECUTIONS_DATA_MAX_AGE=72`.
  - For Code nodes, heavy AI Agent loops, or guaranteed stability, use **at least 1–2 GB RAM**.

## 2. Health Check Fails (`/healthz/readiness`)
- **Symptom:** Render deploy hangs on `Starting...` and fails health check.
- **Cause:** n8n cannot connect to PostgreSQL, migrations are still running, or n8n is listening on the wrong port.
- **Fixes:**
  - Check Render logs for `DB_POSTGRESDB_*` errors or `ECONNREFUSED`.
  - Confirm `PORT=10000` is set on Render and `Dockerfile` is being used (so `PORT` maps to `N8N_PORT`).
  - Confirm `DB_POSTGRESDB_SSL_ENABLED=true` and (for Render internal Postgres only) `DB_POSTGRESDB_SSL_REJECT_UNAUTHORIZED=false`.
  - Wait 2–4 minutes on first boot while initial database migrations complete.

## 3. Webhook URL Shows `http://localhost:5678/...`
- **Symptom:** Webhook node displays a localhost URL instead of `https://<your-service>.onrender.com/...`.
- **Cause:** Missing `N8N_WEBHOOK_URL` / `N8N_EDITOR_BASE_URL`.
- **Fixes:**
  - Our `Dockerfile` auto-maps `RENDER_EXTERNAL_URL` to `N8N_WEBHOOK_URL` and `N8N_EDITOR_BASE_URL` at runtime.
  - If you use a custom domain or need to force it, set `N8N_WEBHOOK_URL=https://<your-domain>/` (with **trailing slash**) in Render Dashboard.
  - Note: `WEBHOOK_URL` was deprecated in n8n 2.35.0; prefer `N8N_WEBHOOK_URL`.

## 4. "Your n8n server is configured to use a secure cookie" Error
- **Symptom:** Browser blocks login locally on `http://...`.
- **Cause:** `N8N_SECURE_COOKIE=true` on a plain HTTP connection.
- **Fixes:**
  - **Local Docker Compose:** set `N8N_SECURE_COOKIE=false` in `.env`.
  - **Render (HTTPS):** keep `N8N_SECURE_COOKIE=true` and `N8N_PROXY_HOPS=1`. Always access via `https://`.

## 5. First Request Takes 30–60 Seconds (Cold Start)
- **Symptom:** Dashboard or webhook times out on the first call after being idle.
- **Cause:** Render Free web services spin down after **15 minutes of inactivity**.
- **Fixes:**
  - Refresh after 30–60 seconds once the container wakes up.
  - In MERN apps calling n8n webhooks, set a generous HTTP timeout (e.g., 60s) or handle retries gracefully.

## 6. Database Connection Error After 30 Days
- **Symptom:** Service stops connecting to Postgres roughly a month after initial setup.
- **Cause:** Render Free PostgreSQL expires strictly **30 days after creation** and is permanently deleted after a 14-day grace period.
- **Fixes:**
  - Upgrade or migrate to an external free PostgreSQL provider (Neon or Supabase) *before* day 30.
  - Remember to transfer the **exact same `N8N_ENCRYPTION_KEY`** so existing credentials remain decryptable.

## 7. Schedule Trigger Not Firing on Time
- **Symptom:** Cron/Schedule workflow missed its scheduled run.
- **Causes & Fixes:**
  - Verify `GENERIC_TIMEZONE=Asia/Kolkata` and `TZ=Asia/Kolkata`.
  - Verify workflow is **Active**.
  - On Render Free, sleeping containers cannot run cron jobs reliably — an always-on plan or external cron trigger (calling a secured webhook) is required for reliable scheduling.

## 8. Local Docker Compose Fails: Missing Variable Error
- **Symptom:** `docker compose up` complains `Set DB_POSTGRESDB_PASSWORD in your .env file`.
- **Fix:** Run `cp .env.example .env`, generate a random `N8N_ENCRYPTION_KEY`, set a strong `DB_POSTGRESDB_PASSWORD`, and re-run `docker compose up -d`.

## 9. Render Build Fails With `429 Too Many Requests` Pulling n8n Image
- **Symptom:** Build log fails at `FROM docker.n8n.io/n8nio/n8n:latest` with `429 Too Many Requests`.
- **Cause:** Shared cloud builder IPs hit anonymous rate limits on `docker.n8n.io` / Docker Hub.
- **Fix:** Use n8n's official GitHub Container Registry image (`ghcr.io/n8n-io/n8n:latest`) in `Dockerfile`.
