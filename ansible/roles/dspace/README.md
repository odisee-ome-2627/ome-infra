# dspace

A DSpace test repository next to an OME node, only for our test environments (staging). Each node
plays one library with its own DSpace, and its cards travel to the other node over peering. Not
part of a node: a library brings its own CMS. Runs before the role `ome`, which then connects the
node to it (`cms_plugin` and the `dspace` block in `config.json`).

1. Starts DSpace (database, Solr, backend; the UI when `dspace_ui_enabled`) in `/opt/dspace`.
2. Generates its passwords on the server (`/opt/dspace/secrets`, readable by root only).
3. Makes the admin in the container, then runs `scripts/dspace_bootstrap.py --skip-admin` and
   `scripts/seed_dspace.py` of the OME repository in a throwaway container.
4. With `dspace_publish_enabled`, after the role `ome`: publishes the new items as cards of the node
   (`tasks/publish.yml`, run from `playbooks/site.yml`). The list of published items is kept in
   `/opt/ome/dspace_published.json`, so a second run publishes nothing.

The admin password is in `/opt/dspace/secrets/admin_password` on the server.

| Variable | Default | What |
|---|---|---|
| `dspace_test_enabled` | `false` | Switch, per environment |
| `dspace_site_name`, `dspace_newsgroup` | test values | The library this node plays: set per host in `hosts.yml` |
| `dspace_publish_enabled` | `false` | Publish the items as cards, per host in `hosts.yml` |
| `dspace_ui_enabled` | `false` | The DSpace UI with the OME page, once CI publishes `ome-dspace-ui` |
| `dspace_rest_port`, `dspace_ui_port` | `8081`, `4001` | Ports (not 8080: the website is there with the role `https_proxy`) |
| `dspace_scripts_ref` | `ome_compose_ref` | Where the setup scripts come from |
