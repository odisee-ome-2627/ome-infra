# monitoring

[Uptime Kuma](https://github.com/louislam/uptime-kuma) on one server, watching every environment
(ADR 0008). The monitors themselves are set in its web interface: see `docs/monitoring.md`.

| Variable | Default | What |
|---|---|---|
| `monitoring_port` | `3001` | Port of the web interface |
| `monitoring_uptime_kuma_image` | pinned version | Image |
| `monitoring_base_dir` | `/opt/monitoring` | Files on the server |
