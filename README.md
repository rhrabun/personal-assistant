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

Wire hermes to executor's MCP endpoint:
`https://<tailnet-dns-name>:8443/mcp?elicitation_mode=browser`. Authenticate
with `hermes mcp login executor --flow device`, and choose **In your browser**
on the consent page. Approvals then return an Executor link instead of being
handled by the agent.

Executor is reachable on the tailnet only, at the HTTPS origin the deploy derives
from `tailscale status` — port 8443. Agents connect to `<origin>/mcp` with OAuth
(recommended) or a personal access token. A PAT defaults to automatic approvals;
add `?elicitation_mode=browser` to its URL. Its data lives in
`data/executor-data`.

## Remote access (tailnet only)

The Webapp is served at `https://<tailnet-dns-name>` via `tailscale serve`, with
the HTTPS certificate issued by Tailscale. Sign-in uses the
`HERMES_DASHBOARD_BASIC_AUTH_{USERNAME,PASSWORD,SECRET}` secrets from the
secret manager. `make hermes-webapp-status` shows the listener.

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
