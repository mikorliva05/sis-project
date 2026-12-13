#!/usr/bin/env bash
set -euo pipefail

for container in sis-app sis-postgres; do
    if docker container inspect "$container" >/dev/null 2>&1; then
        docker stop "$container" >/dev/null

        # The application container may already have been removed by --rm.
        if docker container inspect "$container" >/dev/null 2>&1; then
            docker rm "$container" >/dev/null
        fi
    fi
done

if docker network inspect sis-network >/dev/null 2>&1; then
    docker network rm sis-network >/dev/null
fi

echo "SIS containers and network stopped. Database volume preserved."
