#!/bin/bash
set -euo pipefail
PATH=/usr/sbin:/usr/bin:/sbin:/bin
export PATH

marker=/var/lib/idesir-backup/restart-metabase
[[ -f "$marker" ]] || exit 0
timeout 90 docker start metabase >/dev/null
for ((attempt = 0; attempt < 60; attempt++)); do
    [[ "$(docker inspect -f '{{.State.Running}}' metabase)" == true ]] || exit 1
    ip=$(docker inspect -f '{{range .NetworkSettings.Networks}}{{.IPAddress}}{{end}}' metabase)
    if [[ "$ip" =~ ^[0-9.]+$ ]] \
        && curl --noproxy '*' --fail --silent --max-time 3 "http://$ip:3000/api/health" \
            | grep -Eq '"status"[[:space:]]*:[[:space:]]*"ok"'; then
        rm -f -- "$marker"
        exit 0
    fi
    sleep 2
done
echo "Metabase n'est pas redevenu disponible ; marqueur de récupération conservé." >&2
exit 1
