# ADR 0012 – Our servers run the compose file of the product

- Status: Proposed
- Date: 30-12-2026
- Deciders: infra team

## Context

The role `ome` rendered its own `compose.yml` from a template. Since sprint 4 the product has its
own production compose file, `deploy/compose.yaml`, the one a partner uses with `INSTALL.md`. So
there were two descriptions of one node, and they drifted apart: TLS between peers (the stunnel
container, port 5119) and the node database (`ome-db`) were in the product, but not on our servers.
A change had to be made twice, and our servers did not test what partners run.

Updates differed too: Watchtower ran on every server, so staging and production changed by
themselves, and it was not always clear which version ran where.

## Decision

- The role `ome` **downloads `deploy/compose.yaml`** of one branch or release (`ome_compose_ref`)
  and never changes it. The images come from the same branch or release (`ome_image_tag`), so a
  compose file and its images always belong together.
- What is special to our hosting goes in **`compose.override.yaml`**, which Compose reads next to
  `compose.yaml`: today only the addresses of the peers (`extra_hosts`), because the school network
  has no DNS. What is special to one node is made by the role: `config.json`, `.env`, and the
  secrets and TLS key, generated on the server and never in Git.
- **TLS between peers** on every environment with more than one node. Each node makes its own key;
  the role gives its certificate to the peers. The nftables table of ADR 0010 now guards port 5119.
- **Updates:** Watchtower only on dev (the profile `autoupdate` of the product). Staging and
  production change only when the role runs; it pulls the images every time.
- Test repositories that are not part of a node, such as DSpace on staging (role `dspace`), are
  separate roles and Compose projects, next to the node.

This is the same split as a Helm chart with its values: the product is the chart, our inventory
the values.

## Consequences

- A change to a node is made once, in the product, and our servers test exactly what partners run.
- To roll back staging or production, run the role with the previous release.
- The role must run for all nodes of an environment at once (no `--limit`), because each node needs
  the certificates of the others. The role checks this.
- Our servers depend on the product repository being reachable when the role runs.
- Staging and production no longer update by themselves: someone has to run the role after a
  promotion. Automating that (a CI runner that can reach the school network, or a pull-based
  update on the node) is a next step.

## Alternatives considered

| Alternative | Why not |
|---|---|
| Keep our own compose template | Two descriptions of one node that drift apart; our servers would not test the product |
| Copy `deploy/compose.yaml` into this repository | Still a copy that drifts; only the version would be pinned, which `ome_compose_ref` already does |
| Watchtower everywhere | Staging and production change without anyone knowing; Watchtower needs the Docker socket (root) and checks no signatures |
