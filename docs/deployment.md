# Deployment Guide (Render Blueprint + Free Alternatives)

This guide walks through deploying `n8n-cloud-automation` on **Render** using the Blueprint (`render.yaml`) while staying aware of every free-tier cost and limit.

---

## Cost & Resource Review (Read Before Deploying)

| Resource | Plan in `render.yaml` | Cost | Important Limitation |
| :--- | :--- | :--- | :--- |
| Web Service (`n8n-cloud-automation`) | `free` (0.1 CPU / 512 MB RAM) | \$0/mo | Sleeps after 15 min idle; 30–60s cold start; 750 shared hrs/mo; no persistent disk |
| PostgreSQL (`n8n-postgres`) | `free` (1 GB storage) | \$0 for 30 days | **Expires strictly after 30 days** (+14-day grace period, then permanently deleted) |

If you want to keep your database longer than 30 days at **\$0/mo**, use **Option B (External Free Postgres)** below instead of Render Free Postgres.

Paid upgrade reference (do **not** enable unless you explicitly approve the cost):
- Render Postgres `basic-256mb`: starts around **\$6/mo** + ~\$0.30/GB storage.
- Render Starter Web Service (always-on, 512 MB RAM): starts around **\$7/mo** (note: AI workflows generally need 2 GB RAM / higher plan).

---

## Option A: Deploy with Render Blueprint (Fastest, \$0 for 30 Days)

1. Push this repository to GitHub (make sure `.env` is excluded).
2. Log in to [https://dashboard.render.com](https://dashboard.render.com).
3. Click **New +** → **Blueprint**.
4. Authorize GitHub access for the `n8n-cloud-automation` repository only.
5. Select the repository and branch (`main`).
6. Review the detected resources from `render.yaml`:
   - `n8n-cloud-automation` → Web Service, Docker, Region `singapore`, Plan **`free`**
   - `n8n-postgres` → PostgreSQL 16, Region `singapore`, Plan **`free`**
7. Confirm that **no paid plans** are selected, then click **Apply / Deploy**.
8. Open **Environment** on `n8n-cloud-automation` and **copy your auto-generated `N8N_ENCRYPTION_KEY`** to a secure password manager immediately.
9. Wait for build and startup logs to show:
   - Migrations completed
   - `Editor is now accessible via:`
   - Health check `/healthz/readiness` returns `200 OK`
   - Service status becomes **Live**
10. Open your public URL: `https://<your-service>.onrender.com`
11. Complete the **initial Owner account setup** right away (strong password + email).

> Note: First boot on 512 MB RAM + cold DB migrations can take 2–4 minutes.

---

## Option B: Render Free Web Service + External Free PostgreSQL (Long-Term \$0)

Recommended if you want to avoid Render Postgres expiring after 30 days:

1. Create a free PostgreSQL database on **Neon** (`https://neon.tech`) or **Supabase** (`https://supabase.com`).
2. Copy the database host, port (`5432`), database name, username, and password.
3. On Render, create a **Web Service** (Docker, `singapore`, `free`) pointing to this repo instead of applying the `databases:` block from `render.yaml`.
4. Set these environment variables in Render Dashboard:
   - `PORT=10000`
   - `N8N_PROTOCOL=http`
   - `N8N_PROXY_HOPS=1`
   - `N8N_SECURE_COOKIE=true`
   - `N8N_ENFORCE_SETTINGS_FILE_PERMISSIONS=true`
   - `N8N_ENCRYPTION_KEY=<your-32-byte-random-hex-key>`
   - `DB_TYPE=postgresdb`
   - `DB_POSTGRESDB_HOST=<neon-or-supabase-host>`
   - `DB_POSTGRESDB_PORT=5432`
   - `DB_POSTGRESDB_DATABASE=<db-name>`
   - `DB_POSTGRESDB_USER=<db-user>`
   - `DB_POSTGRESDB_PASSWORD=<db-password>`
   - `DB_POSTGRESDB_SSL_ENABLED=true`
   - (Do **not** set `DB_POSTGRESDB_SSL_REJECT_UNAUTHORIZED=false` for Neon/Supabase because they use valid public TLS certificates.)
   - `GENERIC_TIMEZONE=Asia/Kolkata`
   - `TZ=Asia/Kolkata`
   - `NODE_OPTIONS=--max-old-space-size=384`
   - `EXECUTIONS_DATA_PRUNE=true`
   - `EXECUTIONS_DATA_MAX_AGE=168`
   - `N8N_DIAGNOSTICS_ENABLED=false`
5. Set Health Check Path to `/healthz/readiness`.
6. Deploy and verify **Live** status.

---

## Optional: UptimeRobot Monitoring (Downtime Alerts)

UptimeRobot is useful for **alerting you if your instance goes down**.

> **Important disclaimer:** Do **not** rely on UptimeRobot pings as a guaranteed fix for Render's 15-minute free-tier sleep policy or to guarantee 24/7 execution of scheduled workflows.

Steps:
1. Create a free account at [https://uptimerobot.com](https://uptimerobot.com).
2. Click **Add New Monitor**.
3. Choose **HTTP(s)**.
4. Set **Friendly Name**: `n8n Cloud Health`.
5. Set **URL**: `https://<your-actual-render-url>.onrender.com/healthz`
6. Keep the monitoring interval at the free plan default (5 minutes) — note that external pings consume free instance hours if your service stays awake continuously.
7. Enable email alerts so you are notified if the endpoint stops returning HTTP `200`.

---

## First Verification Workflow

After opening your live n8n dashboard and creating your Owner account:

1. Click **Create Workflow**.
2. Add a **Manual Trigger** node → connect to a **Set / Edit Fields** node (`message: "Hello from Render n8n"`, `timestamp: {{ $now.toISO() }}`).
3. Click **Execute Workflow** and confirm green checkmarks + `Asia/Kolkata` timestamp offset (`+05:30`).
4. Optional Webhook test for MERN integration:
   - Add a **Webhook** node (Method: `POST`, Path: `mern-test`, Response: `Immediately` or `Using 'Respond to Webhook'`).
   - Save and activate the workflow.
   - Send a test `POST` request to `https://<your-service>.onrender.com/webhook/mern-test` and confirm HTTP `200`.
