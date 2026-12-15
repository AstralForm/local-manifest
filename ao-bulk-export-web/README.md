# AO Bulk Export Generator (V5) — Level A website

Client-side generator: paste a Rippling bulk-export dump → download a macOS-ready V5 Bash script.

## Run locally

```bash
cd ao-bulk-export-web
npm install
npm run dev
```

Open the printed local URL (usually `http://localhost:5173`).

## Build

```bash
npm run build
npm run preview
```

## What it generates

Same V5 contract as the skill:

- Interactive prompts (Case, Entity, Company, User_mail, UserID, CID, Senior Lead 1–6)
- `mkdir -p` only (no folder `chmod`)
- Optional Create Jira? / Send Slack?
- ASCII `Rest_of_Details`
- Embedded scoped Jira token + Slack workflow webhook defaults
