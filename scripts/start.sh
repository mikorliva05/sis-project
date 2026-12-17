#!/usr/bin/env bash
set -euo pipefail

project_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
env_file="$project_dir/.env"
container="sis-postgres"
network="sis-network"
volume="sis-postgres-data"
created_container=false

# Bash calls this function through the EXIT trap.
# shellcheck disable=SC2317,SC2329
cleanup() {
    local exit_code=$?
    if (( exit_code != 0 )) && [[ "$created_container" == true ]]; then
        docker rm -f "$container" >/dev/null || true
    fi
}
trap cleanup EXIT

if [[ ! -f "$env_file" ]]; then
    echo "Missing .env. Copy .env.example and set a local password." >&2
    exit 1
fi

if ! docker network inspect "$network" >/dev/null 2>&1; then
    docker network create --driver bridge "$network" >/dev/null
fi

docker volume create "$volume" >/dev/null

if docker container inspect "$container" >/dev/null 2>&1; then
    docker start "$container" >/dev/null
    attached="$(docker inspect --format '{{if index .NetworkSettings.Networks "sis-network"}}yes{{end}}' "$container")"
    if [[ "$attached" != yes ]]; then
        docker network connect "$network" "$container"
    fi
else
    docker run -d \
        --name "$container" \
        --network "$network" \
        --env-file "$env_file" \
        --mount "type=volume,source=$volume,target=/var/lib/postgresql" \
        postgres:latest >/dev/null
    created_container=true
fi

for ((attempt = 1; attempt <= 30; attempt++)); do
    if docker exec "$container" pg_isready -h 127.0.0.1 -U postgres >/dev/null 2>&1; then
        echo "PostgreSQL is ready."

        docker build -f "$project_dir/DockerFile" -t sis-project-app:dev "$project_dir"

        docker run --rm --name sis-app \
            --network "$network" \
            --env-file "$env_file" \
            -e "PGHOST=$container" \
            -e PGUSER=postgres \
            -e PGDATABASE=postgres \
            -e PGCONNECT_TIMEOUT=5 \
            --entrypoint sh \
            sis-project-app:dev \
            -c 'PGPASSWORD="$POSTGRES_PASSWORD" exec /app/build/sis db-check'

        exit 0
    fi
    sleep 1
done

echo "PostgreSQL did not become ready after 30 attempts." >&2
exit 1
