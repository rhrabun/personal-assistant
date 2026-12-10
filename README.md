# Personal Assistant

Self-hosted AI assistant stack (Hermes agent + Executor MCP gateway) with an Ansible provisioning playbook for the VPS it runs on.

# How-To:

## Deploy to a fresh VPS

```
cd ansible
ansible-galaxy collection install ansible.posix community.general
cp example.inventory.yml inventory.yml   # fill in
make run                                 # or: make dry-run to preview
```

- Fill `ansible/inventory.yml` (from `example.inventory.yml`) with the VPS IP and SSH key.
- Secrets go in `ansible/vars/secrets.yml` (from `example.secrets.yml`; encrypt with `ansible-vault`)
- Docker must already be installed on the target - the playbook fails if it is not
- The playbook clones this repo to `~/hermes-agent/stack`, templates `.env` (chmod 600), and brings up the stack
- User must exist and own the deploy paths: run as that `ansible_user`

## After deploy

```
make hermes-setup                       # LLM provider + Telegram channel
```

(`docker exec -it hermes hermes setup`)

Wire hermes to executor's MCP endpoint in hermes config:
`http://executor:4400/mcp` (compose-internal DNS). The bearer token comes from
Bitwarden Secrets Manager as `EXECUTOR_MCP_TOKEN`.

Executor is reachable on the tailnet only, at the origin the deploy derives from
`tailscale status` — port 4400, plain HTTP. Agents connect to `<origin>/mcp` with
a personal access token. Its data lives in `data/executor-data`.

MCP OAuth (remote MCP apps, provider sign-in) needs a secure callback origin, so
on this plain-HTTP origin use token/header auth for those apps. Tailnet HTTPS
certificates plus `tailscale serve --https` lift that limit.

## Remote access (tailnet only)

The Webapp is served at `http://<tailnet-dns-name>:9120` via `tailscale serve`.
Sign-in uses the `HERMES_DASHBOARD_BASIC_AUTH_{USERNAME,PASSWORD,SECRET}` secrets
from Bitwarden Secrets Manager. `make hermes-webapp-status` shows the listener.

## Backups

`restic` snapshots the data dir to a Cloudflare R2 bucket.
The `backup` role schedules a daily backup + prune and a weekly `restic check`.

`restic-db-dump.py` writes consistent copies of the databases to
`.dbsnap/` first, since a torn copy of a WAL-mode database may not open. To
restore: `restic restore latest --target /`, then copy each `.dbsnap/**/*.sqlite`
back over its matching `.db`.

```
make backup-now          # run backup + prune now
make backup-snapshots    # list snapshots
make backup-check        # verify repo integrity
make backup-stats        # repo size
make backup-log          # tail backup log
```

## Local run

```
cp ansible/templates/env.j2 .env   # fill in
docker compose up -d
```

Root `Makefile` covers everyday stack ops.
