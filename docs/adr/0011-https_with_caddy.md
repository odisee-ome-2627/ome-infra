# ADR 0011 – HTTPS for the website with Caddy, as a separate role

- Status: Proposed
- Date: 17-12-2026
- Deciders: infra team

## Context

The website and the API of a node were only reachable over plain HTTP (port 80) on the school
network. Anyone on that network could read or change the traffic.

OME itself does not provide HTTPS: a partner already has a web server with a certificate for its
CMS, and puts OME behind that. Our own servers have no such web server. They are on a private
network, without a public IP address or DNS name, so a public certificate authority cannot check
them the normal way.

## Decision

- A separate role **`https_proxy`** runs **Caddy** in its own Compose project (`/opt/https-proxy`).
  The application and its Compose file stay as they are: only the published port changes.
- One switch per environment, `https_proxy_enabled`, on for staging and production. The role `ome`
  reads it too and then publishes the frontend on `127.0.0.1:8080` only, so nobody can go
  around the proxy.
- Port 443 serves the website. Port 80 only redirects to HTTPS.
- The certificate comes from **Caddy's own certificate authority**, one per server, and Caddy
  renews it by itself. People who use the website add the root certificate of the server to
  their browser (runbook, chapter 9.1).
- Caddy uses the **network of the host**. So firewalld really filters its ports, which it cannot do
  for ports published by Docker (ADR 0010). The container has a read-only file system and only the
  capability to open low ports.

## Alternatives

- **Let's Encrypt with a DNS challenge**: no warning in the browser, also on a private network. It
  needs a domain, a DNS token on every server and a custom Caddy image. Possible later: only the
  `tls` line of the Caddyfile changes.
- **HTTPS in the frontend image**: every partner would have to manage certificates in the product.

## Consequences

- Traffic between Caddy and the frontend is plain HTTP, but never leaves the server.
- A browser without the root certificate shows a warning.
- `/opt/https-proxy/data` holds the private key of the certificate authority (root only). If it is
  lost, Caddy makes a new authority and everyone must trust the new root certificate.
- Caddy's root has no name constraints: it may sign a certificate for any website. Whoever takes
  its key from a server could intercept the traffic of every browser that trusts the root. So the
  runbook trusts it only in a separate Firefox profile, never in the store of the operating system.
  Later: a root that may only sign for our addresses (name constraints).
- Not covered: dev, and the dashboard of Uptime Kuma (port 3001), are still plain HTTP.
