#!/usr/bin/env bash
set -euo pipefail

docker info --format '{{.ServerVersion}}' >/dev/null

for container in sis-app sis-postgres; do
    if state="$(docker container inspect --format '{{.State.Status}}' "$container" 2>/dev/null)"; then
        printf 'Container %s: %s\n' "$container" "$state"
    else
        printf 'Container %s: absent\n' "$container"
    fi
done

if driver="$(docker network inspect --format '{{.Driver}}' sis-network 2>/dev/null)"; then
    printf 'Network sis-network: present (%s)\n' "$driver"
else
    echo "Network sis-network: absent"
fi

if docker volume inspect sis-postgres-data >/dev/null 2>&1; then
    echo "Volume sis-postgres-data: present"
else
    echo "Volume sis-postgres-data: absent"
fi
