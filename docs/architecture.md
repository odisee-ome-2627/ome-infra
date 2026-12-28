# Architecture

Last updated: 09-12-2026

## Overview

Three environments, each on its own VM on the school's Apache CloudStack. Code flows
through the branches of our fork; every environment follows one branch.

```mermaid
flowchart LR
  subgraph GitHub["GitHub (odisee-ome-2627)"]
    F[feature/*] -->|PR + review + CI| M[main]
    M -->|PR, promotion-guard| S[staging]
    S -->|PR, promotion-guard| P[production]
    CI[publish-images workflow]
    GHCR[(GHCR<br/>ome-api, ome-frontend, ome-nntp<br/>tags: dev / staging / production)]
    M & S & P -->|push| CI -->|build + push| GHCR
    INFRA[ome-infra<br/>Ansible + cloud-init + docs]
  end

  subgraph CloudStack["School CloudStack (10.129.80.0/24)"]
    DEV[ome-development<br/>tag dev]
    STG[ome-staging<br/>tag staging<br/>+ Uptime Kuma]
    PRD[ome-production<br/>tag production]
  end

  LAPTOP[Team laptop<br/>ansible-playbook] -->|SSH, configure| DEV & STG & PRD
  INFRA -.-> LAPTOP
  DEV & STG & PRD -->|Watchtower pulls new image| GHCR
  STG -.->|HTTP checks every 60 s| DEV & PRD
  STG -.->|down / up alerts| DISCORD[(Discord<br/>#ome-alerts)]
```

**Who does what**

| Component | Responsibility | Runs when |
|---|---|---|
| `publish-images` (GitHub Actions, fork) | Builds the API, frontend and NNTP images, pushes them to GHCR | push to `main`, `staging`, `production` |
| `promotion-guard` (GitHub Actions, fork) | Only allows `main → staging` and `staging → production` PRs | PR into `staging` / `production` |
| cloud-init | Creates the `ansible` user on a new VM | first boot only |
| Ansible (`ome-infra`) | Configures the server: packages, firewall, Docker, config, app, monitoring | when infrastructure changes |
| Watchtower (on each VM) | Replaces the NNTP, API and frontend containers when a new image appears for its tag | every 5 minutes |
| Uptime Kuma (on `ome-staging`) | Checks frontend and API of every environment, alerts in Discord | every 60 seconds |

## Inside one server

```mermaid
flowchart TB
  USER[Browser] -->|HTTPS :443| PROXY

  subgraph VM["VM (Rocky Linux 10, firewalld, Docker CE)"]
    subgraph NET["Docker network ome_net 172.21.0.0/24"]
      FE[imls-react<br/>nginx + React build<br/>172.21.0.4]
      API[fastapi-server<br/>FastAPI :8000<br/>172.21.0.3]
      NNTP[nntp-server<br/>INN2 :119<br/>172.21.0.2]
    end
    PROXY[Caddy<br/>not on dev: there the browser<br/>reaches the frontend on :80]
    WT[watchtower]
    CFG[/opt/ome/config.json<br/>rendered from Vault, mode 0600/]
    VOL[(volumes nntp-db, nntp-spool<br/>articles, history, backlog)]
  end

  PROXY -->|127.0.0.1:8080| FE
  FE -->|/api/ proxy| API
  API -->|NNTP + auth| NNTP
  CFG -.->|secret ome_config<br/>/run/secrets/ome_config| API & NNTP
  NNTP --- VOL
  WT -.->|updates labelled containers| FE & API & NNTP
  GHCR[(GHCR)] -.-> WT
```

At start, each container reads `/run/secrets/ome_config` with its entrypoint script: the API
renders its `.env`, NNTP renders the INN configuration. No image contains `config.json`
(ADR 0009). INN keeps its articles, history and backlog in the volumes `nntp-db` and
`nntp-spool`, so a new image (from Watchtower or Ansible) keeps them.

### Ports

| Port | Where | Reachable from |
|---|---|---|
| 22/tcp | every VM | school network (SSH, Ansible) |
| 443/tcp | Caddy (role `https_proxy`), staging and production | school network (the application, HTTPS) |
| 80/tcp | Caddy on staging and production (only redirects to HTTPS), `imls-react` on dev | school network |
| 8080/tcp | `imls-react`, staging and production | the server itself only (`127.0.0.1`, for Caddy) |
| 3001/tcp | Uptime Kuma, `ome-staging` only | school network (monitoring dashboard) |
| 8000/tcp | `fastapi-server` | Docker network only (through nginx `/api/`) |
| 119/tcp | `nntp-server` | Only the peers, and only on a node with peers (staging). NNTP peering has no authentication, so the nftables table `ome_nntp` lets only the peers through (ADR 0010). On a node without peers it is not published. |

Docker publishes ports with its own firewall rules, bypassing firewalld. That is why the
firewalld rules only document the intent, and why NNTP needs its own nftables table.

### Where the configuration comes from

| Item | Source | Contains secrets? |
|---|---|---|
| NNTP, API and frontend images | GHCR, built in CI from the fork; nothing is built on the VM | No |
| `/opt/ome/config.json` | Ansible template + Vault, mode 0600 | Yes; mounted as the `ome_config` secret |
| Vault password | each admin's `~/.ansible/ome-vault-password` | never in Git |
| Discord webhook (alerts) | Uptime Kuma data volume on `ome-staging` | never in Git |

## Deployment flow (dev)

```mermaid
sequenceDiagram
  actor Dev as Developer
  participant GH as GitHub (fork)
  participant CI as publish-images
  participant R as GHCR
  participant WT as Watchtower (ome-development)

  Dev->>GH: PR feature → main
  GH->>GH: CI checks + approval (ruleset)
  Dev->>GH: merge
  GH->>CI: push event on main
  CI->>R: push ome-api:dev, ome-frontend:dev, ome-nntp:dev (+ dev-<sha>)
  loop every 5 minutes
    WT->>R: new digest for :dev?
  end
  WT->>WT: pull, recreate container, remove old image
```

Promotion to staging or production is the same flow, started by a PR `main → staging`
or `staging → production`. The tags `ome-nntp:staging` and `ome-nntp:production` only exist
after the first promotion since the NNTP image moved to CI (20-11-2026); until then, the role
`ome` stops before it changes anything on those servers.

## More

- [`monitoring.md`](./monitoring.md): Uptime Kuma, alerts, logging
- [`scalability.md`](./scalability.md): what scaling concretely means for OME
- [`runbook.md`](./runbook.md): add a server, deploy, roll back, troubleshoot
- [`adr/`](./adr/): the decisions behind all of this