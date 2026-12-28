# https_proxy

Puts [Caddy](https://caddyserver.com) in front of the OME website, so browsers use HTTPS. See
ADR 0011 for the reasons, and chapter 9.1 of `docs/runbook.md` for how to switch it on and trust
the certificate.

| Variable | Default | What |
|---|---|---|
| `https_proxy_enabled` | `false` | Switch, per environment. The role `ome` reads it too. `false` also stops Caddy on a server where it ran. |
| `https_proxy_hosts` | IP address and name of the server | Names in the certificate |
| `https_proxy_upstream` | the frontend on `127.0.0.1` | Where Caddy sends the requests |
| `https_proxy_image` | pinned version of Caddy | Image |
| `https_proxy_base_dir` | `/opt/https-proxy` | Files on the server |
