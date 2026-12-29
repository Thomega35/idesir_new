#!/bin/sh
set -eu

if [ "${SSH_ORIGINAL_COMMAND:-}" != backup ]; then
    echo "Commande interdite." >&2
    exit 1
fi
exec /usr/bin/sudo -A /usr/local/libexec/idesir-vps-backup
