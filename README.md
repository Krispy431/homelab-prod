What is this?
--> Just my homelab stacks. Feel free to use or take inspiration, they are public apps which I claim no credit for what so ever, after all.

Something something secrets are somewhere else, don't even bother :p

---

# Layout

```
shared/.env              all NON-secret config (paths, IDs, hostnames). Public!
scripts/
  create-networks.sh     one-time: creates the shared networks
stacks/
  core/                  traefik, socket-proxy, whoami (test)
    traefik/traefik.yaml       Traefik static config
    traefik/dynamic/*.yaml     shared middlewares, Proxmox GUI route
  databases/             postgres, pgadmin
  auth/                  authentik server + worker
  media/                 prowlarr, sonarr, radarr, lidarr, flaresolverr,
                         qbittorrent, sabnzbd, seerr
  emby/                  emby (to be replaced by Jellyfin)
  bookorbit/  planka/  homepage/  cdn/
```

- **Config** (this repo) is separate from **state** (`${APPDATA}`, Docker volumes). State never goes in Git.
- **Networks:**
  - `proxy`: Traefik + all web UIs
  - `database`: internal, no internet. Postgres + apps that use it
  - `socket`: internal. socket-proxy + Traefik + Homepage

# Secrets

Secrets come from **Bitwarden Secrets Manager**, project `prod`. Dockhand injects them at deploy time.
Names the stacks expect:

| Secret | Used by |
|---|---|
| `CF_DNS_API_TOKEN` (**new**) | core: Traefik. Cloudflare token, *Zone → DNS → Edit*, krispy.fi only |
| `POSTGRES_PASSWORD` | databases (postgres, pgadmin) |
| `PGA_DEFAULT_PASS` | databases (pgadmin) |
| `SMTP_USERNAME` (**new**: was `PGA_MAIL_USERNAME`) | pgadmin, authentik |
| `SMTP_PASSWORD` | pgadmin, authentik |
| `AUTHENTIK_SECRET_KEY`, `PG_PASS` | auth |
| `JWT_SECRET`, `SETUP_BOOTSTRAP_TOKEN`, `DATABASE_URL`, `BOOK_REQUEST_ENCRYPTION_KEY` | bookorbit |
| `PLANKA_DB_PASSWORD`, `PLANKA_SECRET_KEY` | planka |

Missing required secrets make the deploy fail with a clear message, on purpose.

# Dockhand setup (one Git stack per folder)

| Field | Value |
|---|---|
| Stack name | `core`, `databases`, … (same as the folder) |
| Repository | `Krispy431/homelab-prod`, branch `main` |
| Compose file path | `stacks/<name>/compose.yaml` |
| Additional env file | `shared/.env` (check whether Dockhand wants it relative to the repo root or to the compose file: `../../shared/.env`) |
| Secret provider | Bitwarden, project `prod` |

## ⚠️ Dockhand: bind-mount paths

`stacks/core` mounts files **from the repo** (`./traefik/...`). Dockhand runs `docker compose` *inside its own container*, but the Docker daemon resolves bind-mount paths on the **host**. That only works if Dockhand's Git checkout folder exists **at the same path on the host and inside the Dockhand container**, e.g. `-v /opt/dockhand/git:/opt/dockhand/git` with `GIT_REPOS_DIR=/opt/dockhand/git`.
Check this before deploying `core`. If Traefik starts with no config, or the dynamic folder is empty, this is why.

# Runbook

## Phase 0: before touching anything
1. Fill every `TODO` in `shared/.env` and check every `CHECK`.
2. Add the new secrets (`CF_DNS_API_TOKEN`, `SMTP_USERNAME`) to Bitwarden.
3. Fill in the Proxmox IP and hostname in `stacks/core/traefik/dynamic/proxmox.yaml`.
4. Compare the old `.env` / `.env.authentik` with the new stacks. `env_file:` is gone, so anything an app needed from those files must now be listed explicitly.

> ## ⚠️ BACKUP GATE: NOTHING BELOW THIS LINE WITHOUT BACKUPS ⚠️
> - [ ] `docker exec postgres pg_dumpall -U postgres > /somewhere/off-the-vm/all.sql`, and check the file isn't tiny or empty
> - [ ] Copy of `${APPDATA}`
> - [ ] Copy of the `planka` volume
> - [ ] Proxmox snapshot or vzdump of VM 100

## Phase 1: Traefik dry run (old stack keeps running)
1. `scripts/create-networks.sh` on the server.
2. Deploy `core`. Traefik listens on **8080/8443** (see `shared/.env`).
3. Watch `docker logs -f traefik` until the wildcard certificate is issued.
4. From a LAN machine:
   `curl --resolve whoami.krispy.fi:8443:<VM-IP> https://whoami.krispy.fi:8443`
   should return whoami's output **with a valid certificate** (no `-k` needed).

## Phase 2: cutover (maintenance window)
1. **Backup gate done?**
2. In Dockhand, **turn off scheduled sync** on the old `homeserver` stack, then stop it. Never `down -v`.
3. Deploy in order, checking each one before the next:
   `databases` → `auth` → `bookorbit`, `planka`, `homepage`, `cdn`, `emby` → `media`
4. In `shared/.env` set `TRAEFIK_HTTP_PORT=80` and `TRAEFIK_HTTPS_PORT=443`, then redeploy `core`.
5. Test every hostname, from the LAN and from outside (mobile data).

**Rollback:** stop the new stacks, then start the old `homeserver` stack again in Dockhand. Its files are untouched in the old repo.

## After the cutover
- Check that secrets reach only the containers that list them: `docker exec <container> env`.
- Remove the `whoami` test service.
- Phase 3 in the plan: Authentik in front of apps, removing ports, restart/permission clean-ups.
