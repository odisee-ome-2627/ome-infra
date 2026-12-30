# docker

Docker Engine and the Compose plugin, from Docker's own repository (ADR 0007). Removes Podman and
older Docker packages first, and loads the kernel modules Docker needs. It reboots once when the
running kernel does not match the installed modules.

| Variable | Default | What |
|---|---|---|
| `docker_packages` | docker-ce, the Compose and Buildx plugins, … | Packages |
| `docker_conflicting_packages` | podman, runc, old Docker packages | Removed first |
| `docker_kernel_modules` | `xt_addrtype`, `br_netfilter` | Loaded now and at boot |
| `docker_repo_url`, `docker_gpg_key_url`, `docker_key_id` | Docker's RHEL repository | Where the packages come from, and the key that signs them |
