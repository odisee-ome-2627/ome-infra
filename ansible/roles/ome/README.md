# ome

Runs an OME node. The node itself is the product: `deploy/compose.yaml` of the OME repository, the
same file a partner uses with `INSTALL.md`. This role never changes it. It only adds what belongs
to our hosting and to one node:

| File in `/opt/ome` | Made by | What |
|---|---|---|
| `compose.yaml` | downloaded from the branch or release in `ome_compose_ref` | The node (product) |
| `compose.override.yaml` | template | Only our hosting: the addresses of the peers (no DNS on the school network) |
| `.env` | template | Registry, version, ports, Watchtower on dev only |
| `config.json` | template | Name, peers, NNTP users, CMS plugin (and the `dspace` block with the role `dspace`) |
| `ome_db_password`, `api_key` | generated once on the server | Secrets: never typed, never in Git |
| `tls/` | generated once on the server | The key of the node (it never leaves the server), its certificate, and the certificates of its peers |

Every other host in `ome_nodes` becomes a peer, over TLS on port 5119. An nftables table
(`ome_nntp`, ADR 0010) opens that port for the peers only. Staging and production change only when
this role runs (`pull: always`); dev also has Watchtower.

Run it for all nodes of an environment at once (no `--limit`): each node needs the certificates of
the others.

| Variable | Default | What |
|---|---|---|
| `ome_env` | required, in `inventories/<env>/group_vars/all/vars.yml` | dev, staging or production |
| `ome_compose_ref` | the branch of the environment | Where `compose.yaml` comes from: a branch or a release |
| `ome_image_tag` | the name of the environment | The images: an environment tag, or a release such as `2026.12.29` |
| `ome_autoupdate` | `true` on dev only | Watchtower |
| `ome_tls_port` | `5119` | Port of the peers |
| `ome_hostname` | `<host>.ome.internal` | Name of the node, in its certificate |
| `vault_ome_nntp_user_password`, `vault_ome_nntp_debug_password` | in `vault.yml` | Passwords of the NNTP users |
