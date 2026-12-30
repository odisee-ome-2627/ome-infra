# common

The base of every server, before anything else runs: packages, time zone, firewalld and SSH.
Only the keys in `common_admin_keys` may log in as the admin user; any other key is removed.

| Variable | Default | What |
|---|---|---|
| `common_admin_keys` | `[]` (the role stops when empty) | Public SSH keys of the team, in `playbooks/group_vars/all/admin_keys.yml` |
| `common_admin_user` | `ansible` | The user Ansible logs in with (made by `cloud-init/bootstrap.yml`) |
| `common_packages` | vim, git, curl, wget, firewalld, … | Base packages |
| `common_timezone` | `Europe/Brussels` | Time zone |
