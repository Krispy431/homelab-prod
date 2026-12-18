# Notes for Claude (and humans)

Production Docker stacks for Kris's homelab (Proxmox VM 100, domain krispy.fi).
Deployed by **Dockhand** as one Git stack per `stacks/<name>/compose.yaml`.

## Rules
- **This repo is public.** No secrets in any file, ever. Secrets come from
  Bitwarden Secrets Manager (project "Homelab") through Dockhand at deploy time.
- Non-secret config lives in two kinds of env files, both committed:
  - `stacks/<name>/.env`: values only that stack uses. Loaded automatically (it sits
    next to the compose file).
  - `shared/.env`: values used by MORE than one stack. Set as Dockhand's
    "Additional env file" on every stack.
- Every variable is defined in exactly ONE of those files. Dockhand's precedence is
  editor > `shared/.env` > stack `.env`, so a duplicate silently loses to the shared value.
- Naming: a stack-specific variable starts with its stack's folder name in capitals
  (`MEDIA_SONARR_HOSTNAME` → `stacks/media/.env`). Shared variables have NO stack
  prefix (`TIMEZONE`, `SMTP_HOST`) → `shared/.env`. The name tells you the file.
  Secret names in Bitwarden keep their existing names.
- Never use `env_file:` in a service. Pass values one by one with `environment:`.
- Networks `proxy`, `database` and `socket` are external (`scripts/create-networks.sh`).
- Web UIs are exposed through Traefik labels (`traefik.enable=true`), never by
  adding new published ports.
- Never suggest `docker compose down -v` on production: it deletes volumes.
- Kris is learning: explain what changes do and why, not just what to type.
- Before generating code into a file or anything outside the chat, ask for confirmation so I can try writing it myself. If I agree, leave the code uncommented so I can annotate it.
- When describing steps we'll walk through later, label that part clearly as "OVERVIEW — don't do these yet" and keep it visibly separate from the steps I should do now ("Do now"). Never mix the two in one list.

## Deploy order
core → databases → auth → everything else. See README.md for the runbook.
