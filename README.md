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
`http://executor:4788/mcp` (compose-internal DNS, loopback-only).

Executor is reachable on the tailnet only, at the origin the deploy derives from
`tailscale status`. Agents connect to `<origin>/mcp` with a personal access token.

Two Executor instances run side by side:

| | v1 | v2 |
| --- | --- | --- |
| image | `executor-selfhost:1.6.11` | `executor-selfhost:beta` |
| tailnet port | 4788 | 4789 |
| container port | 4788 | 4400 |
| data | `data/executor-data` | `data/executor-v2-data` |

v2 does not migrate v1 data (`/app/data`, apps model, first-run setup UI), so
accounts and apps are re-added there: open the v2 origin, complete **Set up
Executor**, add apps, reconnect accounts, mint a new personal access token.

v2 is served over HTTPS (`tailscale serve --https`) because its OAuth callback
URL has to be a secure origin for provider and MCP OAuth flows; v1 stays plain
HTTP on its own port.

Cut over by swapping the ports in `ansible/vars/defaults.yml`
(`executor_port: 4789`, `executor_v2_port: 4788`) and re-running the playbook —
tailscale serve follows the vars, so MCP clients keep the same origin. To drop
v1 afterwards, set `enable_executor: false`; its data dir stays in place.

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
