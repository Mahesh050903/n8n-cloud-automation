# Workflows Directory

Store sanitized, shareable n8n workflow JSON exports here to showcase your automation projects on GitHub.

## Safety Rules Before Committing Any Workflow
1. **Never commit API keys, bearer tokens, passwords, or private webhook URLs.**
2. Replace sensitive headers/tokens with placeholders or n8n Credentials.
3. Files matching `workflows/*.secret.json` and `workflows/*credentials*.json` are ignored by `.gitignore`, but always inspect `git diff --staged` before pushing.

## Naming Convention
- `01-test-webhook-hello.json` — Initial health/webhook verification workflow
- `02-mern-lead-ai-summary.json` — Example MERN backend webhook → AI summary → notification

## Quick MERN Integration Example (Express.js)

Send events from your Node.js/Express backend (never directly from React with secret headers):

```javascript
// server/routes/contact.js
const response = await fetch(`${process.env.N8N_BASE_URL}/webhook/mern-test`, {
  method: "POST",
  headers: {
    "Content-Type": "application/json",
    "x-webhook-secret": process.env.N8N_WEBHOOK_SECRET,
  },
  body: JSON.stringify({
    name: req.body.name,
    email: req.body.email,
    message: req.body.message,
  }),
});

if (!response.ok) {
  throw new Error(`n8n webhook failed with status ${response.status}`);
}
```
