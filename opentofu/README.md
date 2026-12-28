# OpenTofu: our nodes in a public cloud

OpenTofu creates the cloud part of a node: its network, a fixed public address, a Debian VM and
the firewall rules. The node itself (Docker, `config.json`, `compose.yaml`) is installed on the VM
by following the install guide of the product, like a partner would.

This is how our team hosts its nodes. A partner does not need OpenTofu: the install guide works on
any Linux server.

| Folder | What |
| ------ | ---- |
| `modules/ome-node-gcp/` | One OME node on Google Cloud. Reusable: nothing of ours in it. |
| `production/` | Our production node `ome-prod-1` (project `ome-production`) and the budget alert. |

## Before the first run (once per project)

1. Log in twice: `gcloud auth login` (you) and `gcloud auth application-default login` (OpenTofu).
2. Turn on the Cloud Resource Manager API by hand. OpenTofu needs it to read which APIs are on, so it
   cannot turn it on itself:

   ```shell
   gcloud services enable cloudresourcemanager.googleapis.com --project ome-production
   ```

3. Give everyone who logs in on the VM two roles in the project (IAM): `IAP-secured Tunnel User`
   (`roles/iap.tunnelResourceAccessor`) for the tunnel and `Compute OS Admin Login`
   (`roles/compute.osAdminLogin`) for OS Login with `sudo`. OpenTofu turns on the IAP API itself.

## Run

```shell
cd opentofu/production
export TF_VAR_billing_account=<ID from Billing → Account management>  # kept out of Git
tofu init
tofu plan
tofu apply
```

A second `tofu plan` must show `No changes`.

## DNS name

The node's name is `ome-odisee.duckdns.org` (DuckDNS, free). It points at the output `public_ip`
(`tofu output public_ip`). The address is fixed, so the record was set once by hand; no updater runs.
The DuckDNS account and its token belong to the team's OME infra mailbox (admin: Mattis) and are
never in Git.

## Log in on the VM

SSH is only open to Google's Identity-Aware Proxy (IAP), never to the internet. You log in with your
Google account (OS Login); `gcloud` makes an SSH key on first use and adds it to your account:

```shell
gcloud compute ssh ome-prod-1 --zone europe-west1-b --project ome-production --tunnel-through-iap
```

## Protection against deleting the node

The node's data is on the boot disk. The VM has `deletion_protection` and `prevent_destroy`, so
neither the console nor `tofu destroy` can delete it by mistake. A newer Debian image does not
rebuild it either. A separate data disk and offsite backups come later.

## Peers

Port 119 is closed until `peer_ips` in `production/main.tf` lists a peer. On the VM, the node's own
firewall (`ome_nntp`) checks the peers again.

Ping (ICMP) is open to everyone, so peers and admins can check that the node is up. It opens no port.

## State

The state (`terraform.tfstate`) is local for now and never in Git (`.gitignore`). Later it moves to
a Cloud Storage bucket, so the team can share it.
