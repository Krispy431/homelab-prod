# Notes for Claude (and humans)

Production Docker stacks for Kris's homelab (Proxmox VM 100, domain krispy.fi).
Deployed by **Dockhand** as one Git stack per `stacks/<name>/compose.yaml`.

## Rules
- **This repo is public.** No secrets in any file, ever. Secrets come from
  Bitwarden Secrets Manager (project "prod") through Dockhand at deploy time.
- `shared/.env` holds all non-secret config and is the only env file.
- Never use `env_file:` in a service. Pass values one by one with `environment:`.
- Networks `proxy`, `database` and `socket` are external (`scripts/create-networks.sh`).
- Web UIs are exposed through Traefik labels (`traefik.enable=true`), never by
  adding new published ports.
- Never suggest `docker compose down -v` on production: it deletes volumes.
- Kris is learning: explain what changes do and why, not just what to type.
- Before generating code into a file or anything outside the chat, ask for confirmation so I can try writing it myself. If I agree, leave the code uncommented so I can annotate it.

## Deploy order
core → databases → auth → everything else. See README.md for the runbook.
