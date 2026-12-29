# Security Guide

Follow every item below before sharing webhooks publicly or connecting production MERN apps.

---

## 1. Encryption Key (`N8N_ENCRYPTION_KEY`)
- Generated automatically by Render (`generateValue: true`) or locally with:
  ```bash
  node -e "console.log(require('crypto').randomBytes(32).toString('hex'))"
  ```
- **Back it up immediately** in a password manager.
- **If lost or changed**, every credential saved in PostgreSQL (API keys, OAuth tokens, SMTP passwords) becomes **permanently undecryptable**.
- **Never** commit `N8N_ENCRYPTION_KEY` to GitHub.

## 2. Editor Protection
- Immediately after deployment, visit the public URL and create your **Owner account** with a strong unique password.
- Enable **2FA (Two-Factor Authentication)** inside n8n Settings → Personal if available in your instance version.
- Never share Owner credentials in code, screenshots, or GitHub repos.

## 3. HTTPS & Cookie Security
- On Render, TLS terminates at Render's edge proxy (`https://*.onrender.com`).
- `N8N_PROXY_HOPS=1` ensures n8n trusts Render's forwarding headers (`X-Forwarded-For`, `X-Forwarded-Proto`).
- `N8N_SECURE_COOKIE=true` ensures session cookies travel strictly over HTTPS.
- `N8N_ENFORCE_SETTINGS_FILE_PERMISSIONS=true` enforces `0600` permissions on n8n's config file.
- Local Docker Compose binds port `5678` to `127.0.0.1` only, so it is not exposed on your local network.

## 4. Database Protection
- Render Blueprint sets `ipAllowList: []` on `n8n-postgres`, restricting connections to **Render internal private network only** (no public DB access).
- `DB_POSTGRESDB_SSL_ENABLED=true` encrypts traffic between n8n and Postgres.
- `DB_POSTGRESDB_SSL_REJECT_UNAUTHORIZED=false` is set **only** because Render internal Postgres uses self-signed TLS certificates. Remove this (or set to `true`) if you migrate to Neon/Supabase or another database with public CA certificates.
- Never use default/weak DB passwords locally in `.env`.

## 5. Secrets & GitHub Hygiene
- `.gitignore` excludes `.env`, `*.key`, `*.pem`, `*.sql`, `*.dump`, `n8n_data/`, `postgres_data/`, and `workflows/*credentials*.json`.
- `.dockerignore` prevents secrets and docs from entering the Docker build context.
- **Before pushing any exported workflow JSON**, open it and confirm it contains **no API keys, tokens, or personal webhook secrets** (n8n strips credentials by default, but HTTP Header nodes or Set nodes can still contain hardcoded keys!).
- Never commit real webhook URLs if they allow unauthenticated destructive actions.

## 6. Securing MERN ↔ n8n Webhooks
- In production webhooks, enable **Header Auth** (e.g., `x-webhook-secret: <random-token>`) on the n8n Webhook node.
- Store that secret in your MERN backend `.env` (never in React frontend code!).
- Validate incoming payloads in n8n before forwarding to AI APIs or databases.

## 7. Backups & Retention
- Export important workflows to JSON regularly (without secrets).
- Track Render Free PostgreSQL's **30-day expiration date** from creation day and back up (`pg_dump`) or migrate before day 30.
- `EXECUTIONS_DATA_PRUNE=true` and `EXECUTIONS_DATA_MAX_AGE=168` (7 days) automatically clean old execution logs so your 1 GB database does not fill up.
