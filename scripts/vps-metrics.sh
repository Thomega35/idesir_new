#!/bin/sh
set -eu
PATH=/usr/bin:/bin
export PATH

if [ "${SSH_ORIGINAL_COMMAND:-}" != metrics ]; then
    echo "Commande interdite." >&2
    exit 1
fi

df -Pk / | awk 'NR == 2 {
    if ($2 !~ /^[0-9]+$/ || $4 !~ /^[0-9]+$/) exit 1
    printf "idesir_vps_disk_size_bytes %.0f\nidesir_vps_disk_available_bytes %.0f\n", $2 * 1024, $4 * 1024
    found = 1
} END { if (!found) exit 1 }'
awk '
    $1 == "MemTotal:" { total = $2 }
    $1 == "MemAvailable:" { available = $2 }
    END {
        if (total !~ /^[0-9]+$/ || available !~ /^[0-9]+$/) exit 1
        printf "idesir_vps_memory_total_bytes %.0f\nidesir_vps_memory_available_bytes %.0f\n", total * 1024, available * 1024
    }
' /proc/meminfo
awk 'NR == 1 {
    if ($1 !~ /^[0-9]+([.][0-9]+)?$/) exit 1
    printf "idesir_vps_uptime_seconds %s\n", $1
    found = 1
} END { if (!found) exit 1 }' /proc/uptime
