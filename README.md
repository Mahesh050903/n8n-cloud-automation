# n8n Cloud Automation

> Self-hosted **n8n** workflow automation platform configured with **Docker**, **PostgreSQL**, and a **Render Blueprint** — built for learning automation, connecting **MERN stack** apps via webhooks, and deploying AI workflows securely with minimal or zero initial cost.

**Suggested GitHub Repository Description:**  
`Production-structured self-hosted n8n automation platform using Docker, PostgreSQL, and Render Blueprint — ready for MERN webhooks, AI workflows, and Asia/Kolkata scheduling.`

---

## Features

- **Official n8n Docker Image** (`docker.n8n.io/n8nio/n8n:latest`) running as non-root `node` user under `tini`.
- **PostgreSQL Persistence** for workflows, credentials, and execution history (local `postgres:16-alpine` or cloud Postgres).
- **Render Blueprint (`render.yaml`)** with automatic `N8N_ENCRYPTION_KEY` generation, internal private DB networking (`ipAllowList: []`), `/healthz/readiness` check, and runtime `PORT` mapping.
- **Reverse-Proxy Safe HTTPS** using Render TLS termination, `N8N_PROXY_HOPS=1`, `N8N_SECURE_COOKIE=true`, and current `N8N_WEBHOOK_URL` (replacing deprecated `WEBHOOK_URL`).
- **Asia/Kolkata Timezone** (`GENERIC_TIMEZONE` and `TZ`).
- **512 MB Free-Tier Optimization** with `NODE_OPTIONS=--max-old-space-size=384` and automatic execution pruning (`168` hours / 7 days).
- **Zero Hardcoded Secrets** with strict `.gitignore` and `.dockerignore`.

---

## Technology Stack

| Layer | Technology |
| :--- | :--- |
| Workflow Engine | n8n (Official Docker image) |
| Database | PostgreSQL 16 |
| Containerization | Docker & Docker Compose |
| Cloud Hosting | Render (Web Service + Blueprint IaC) |
| Version Control | Git & GitHub |
| Optional Monitoring | UptimeRobot (HTTP monitor) |

---

## Architecture

```mermaid
flowchart LR
    U["User Browser / Mobile"] -->|"HTTPS (443)"| R["Render Edge Proxy (TLS)"]
    M["MERN App / Webhook Caller"] -->|"HTTPS POST /webhook/..."| R
    R -->|"HTTP -> $PORT (10000)"| N["n8n Docker Container (node user)"]
    N -->|"Private Network + TLS (SSL)"| P[("PostgreSQL 16 (Internal Only)")]
    UR["UptimeRobot (Optional)"] -.->|"GET /healthz"| R
```

---

## Project Structure

```text
n8n-cloud-automation/
├── Dockerfile              # Official n8n image + Render PORT/URL runtime mapping
├── docker-compose.yml      # Local development stack (n8n + PostgreSQL 16)
├── render.yaml             # Render Blueprint (Docker web service + Postgres)
├── .dockerignore           # Keeps secrets/docs out of Docker build context
├── .gitignore              # Prevents committing .env, backups, or secrets
├── .env.example            # Template environment variables (safe to commit)
├── README.md               # Project overview and quickstart
├── docs/
│   ├── deployment.md       # Step-by-step Render Blueprint & free DB alternatives
│   ├── security.md         # Encryption key, auth, HTTPS, DB & backup checklist
│   └── troubleshooting.md  # Common Render, Docker, DB & webhook fixes
└── workflows/
    └── README.md           # Workflow export conventions & MERN webhook guide
```

---

## Local Setup (Docker Compose)

1. **Clone the repository**
   ```bash
   git clone https://github.com/<your-username>/n8n-cloud-automation.git
   cd n8n-cloud-automation
   ```

2. **Create your `.env` file**
   ```bash
   cp .env.example .env
   ```

3. **Generate a strong encryption key**
   ```bash
   node -e "console.log(require('crypto').randomBytes(32).toString('hex'))"
   ```
   Paste the output into `N8N_ENCRYPTION_KEY` and set a strong `DB_POSTGRESDB_PASSWORD` inside `.env`.

4. **Start the stack**
   ```bash
   docker compose up -d
   ```

5. **Open n8n**
   - Dashboard: `http://localhost:5678`
   - Health check: `http://localhost:5678/healthz/readiness`

---

## Render Cloud Deployment

See the full walkthrough in [`docs/deployment.md`](docs/deployment.md).

Summary:
1. Push this repo to GitHub (verify `.env` is **not** committed).
2. Sign in to [Render](https://render.com) → **New +** → **Blueprint**.
3. Connect this GitHub repository.
4. Review the Blueprint resources (**both `plan: free` — \$0 initially**) and **stop before enabling any paid upgrade**.
5. Deploy, monitor build logs until status is **Live**, and open your `https://<service>.onrender.com` URL.
6. Create the initial n8n Owner account immediately so the editor is never left unprotected.

---

## Free-Tier Limitations (Important!)

Read this carefully before relying on free tiers:

1. **Render Free Web Service (0.1 CPU / 512 MB RAM)**
   - **Sleeps after 15 minutes** of inactivity (~30–60s cold start on the next request).
   - **Scheduled/Cron triggers are unreliable** while the instance is asleep.
   - **750 free instance hours/month** shared across your workspace.
   - **No persistent disk** on the free plan (workflows/credentials persist in PostgreSQL, not local disk).
   - Heavy AI/LLM nodes or large binary files can trigger **OOM crashes** on 512 MB RAM.

2. **Render Free PostgreSQL (1 GB storage)**
   - **Expires strictly 30 days after creation**, followed by a **14-day grace period**, then **permanent deletion** unless upgraded to a paid plan (Basic-256MB starts at \$6/month + ~\$0.30/GB storage).
   - **Long-term \$0 alternative:** Use an external free-tier PostgreSQL database such as **Neon** or **Supabase**, and set `DB_POSTGRESDB_*` in the Render Dashboard instead of relying on the 30-day Render Free database.

3. **UptimeRobot Pings**
   - Optional UptimeRobot HTTP monitoring is great for **downtime alerts** (pointing to `https://<your-service>.onrender.com/healthz`).
   - It is **not** a guaranteed workaround for Render sleep policies, free instance-hour limits, or 24/7 SLA execution.

---

## Environment Variable Guide

All variables follow current official n8n documentation. See [`.env.example`](.env.example) for defaults and comments.

| Variable | Purpose |
| :--- | :--- |
| `N8N_HOST` | Hostname used by n8n (auto-mapped from `RENDER_EXTERNAL_HOSTNAME` on Render) |
| `N8N_PORT` | HTTP port n8n listens on (`5678` locally, mapped from Render `$PORT` in `Dockerfile`) |
| `N8N_PROTOCOL` | Internal server scheme (`http` behind a TLS-terminating proxy like Render) |
| `N8N_WEBHOOK_URL` | Public HTTPS base URL for webhooks (replaces deprecated `WEBHOOK_URL` in n8n 2.35.0+) |
| `N8N_EDITOR_BASE_URL` | Public URL for editor UI links & OAuth redirects |
| `N8N_PROXY_HOPS` | Number of trusted reverse proxies (`1` on Render, `0` locally) |
| `N8N_ENCRYPTION_KEY` | Secret key encrypting all stored credentials (**back it up safely!**) |
| `N8N_SECURE_COOKIE` | `true` on HTTPS (Render), `false` only on plain HTTP localhost |
| `DB_TYPE` | `postgresdb` |
| `DB_POSTGRESDB_HOST` | PostgreSQL hostname (Render internal host or external host) |
| `DB_POSTGRESDB_PORT` | PostgreSQL port (`5432`) |
| `DB_POSTGRESDB_DATABASE` | Database name |
| `DB_POSTGRESDB_USER` | Database user |
| `DB_POSTGRESDB_PASSWORD` | Database password |
| `DB_POSTGRESDB_SSL_ENABLED` | `true` on Render / cloud Postgres, `false` on local Docker Compose |
| `DB_POSTGRESDB_SSL_REJECT_UNAUTHORIZED` | `false` only for Render internal self-signed TLS certs |
| `GENERIC_TIMEZONE` / `TZ` | `Asia/Kolkata` |
| `EXECUTIONS_DATA_PRUNE` / `MAX_AGE` | Auto-prune old execution logs (`true` / `168` hrs) |
| `NODE_OPTIONS` | `--max-old-space-size=384` on 512 MB RAM containers |

---

## Security & Troubleshooting

- Security checklist & backup strategy: [`docs/security.md`](docs/security.md)
- Troubleshooting common errors: [`docs/troubleshooting.md`](docs/troubleshooting.md)
- Exporting workflows & MERN integration: [`workflows/README.md`](workflows/README.md)

---

## Screenshots

> Add your actual screenshots inside `docs/screenshots/` after deployment and update the paths below.

- `docs/screenshots/n8n-dashboard.png` — *Placeholder: n8n Dashboard running on Render*
- `docs/screenshots/first-workflow.png` — *Placeholder: First verified Webhook / test workflow execution*
- `docs/screenshots/render-blueprint.png` — *Placeholder: Render Web Service & PostgreSQL Live status*

---

## Future Improvements

- Migrate database to **Neon Serverless Postgres** (or paid managed Postgres) before the 30-day Render Free expiry.
- Pin `docker.n8n.io/n8nio/n8n` to a tested semantic version tag for reproducible releases.
- Add 1–2 real-world AI automation workflows (e.g., MERN lead capture → AI summary → email/Telegram alert).
- Add automated GitHub Actions YAML/Dockerfile linting.
- Move to an always-on host (e.g., Oracle Cloud Always Free ARM VPS or paid starter server) if 24/7 cron triggers or heavy AI nodes are needed.

---

## License

MIT — feel free to learn from and adapt this template (never commit real secrets).
