#!/usr/bin/env bash
# Makes the TLS certificate and key of a node for TLS between peers (docs/runbook.md, 4.5) and
# writes them into the inventory: the certificate into host_vars/<node>/vars.yml (public) and the
# key into host_vars/<node>/vault.yml, encrypted with ansible-vault. The key is never on disk
# unencrypted outside a temporary folder that is removed at the end.
#
# Run it from the folder ansible/:
#   scripts/new-tls-cert.sh inventories/<env> <node-name> [<node-name> ...]
# <node-name> is the name of the node in hosts.yml (or its ome_hostname, if one is set).
# A node that already has a vars.yml or vault.yml in host_vars is skipped: remove both files
# first to make a new certificate (and run site.yml for every node, so the peers pin it).
set -euo pipefail

if [ "$#" -lt 2 ]; then
	echo "Usage: $0 inventories/<env> <node-name> [<node-name> ...]" >&2
	exit 1
fi
inventory=$1
shift
if [ ! -d "${inventory}" ]; then
	echo "Inventory folder ${inventory} not found (run this from the folder ansible/)." >&2
	exit 1
fi

tmp=$(mktemp -d)
trap 'rm -rf "${tmp}"' EXIT

for name in "$@"; do
	if ! printf '%s' "${name}" | grep -qE '^[A-Za-z0-9]([A-Za-z0-9.-]*[A-Za-z0-9])?$'; then
		echo "${name}: not a valid host name, skipped." >&2
		continue
	fi
	dir="${inventory}/host_vars/${name}"
	if [ -e "${dir}/vars.yml" ] || [ -e "${dir}/vault.yml" ]; then
		echo "${name}: ${dir} already has vars.yml or vault.yml, skipped." >&2
		continue
	fi
	mkdir -p "${dir}"
	openssl req -x509 -newkey ec -pkeyopt ec_paramgen_curve:prime256v1 -nodes -days 365 \
		-keyout "${tmp}/${name}.key" -out "${tmp}/${name}.crt" \
		-subj "/CN=${name}" -addext "subjectAltName=DNS:${name}" 2>/dev/null
	{
		echo "---"
		echo "# Certificate of this node for TLS between peers (public: the peers pin it)."
		echo "ome_tls_cert: |"
		sed 's/^/  /' "${tmp}/${name}.crt"
	} > "${dir}/vars.yml"
	{
		echo "---"
		echo "vault_ome_tls_key: |"
		sed 's/^/  /' "${tmp}/${name}.key"
	} > "${tmp}/${name}.vault.yml"
	ansible-vault encrypt --output "${dir}/vault.yml" "${tmp}/${name}.vault.yml"
	rm -f "${tmp}/${name}.key" "${tmp}/${name}.vault.yml"
	echo "${name}: certificate in ${dir}/vars.yml, key in ${dir}/vault.yml (encrypted)."
	openssl x509 -in "${tmp}/${name}.crt" -noout -enddate
done
