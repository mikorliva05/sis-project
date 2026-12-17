#!/usr/bin/env bash
set -euo pipefail

script_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
volume="sis-postgres-data"

docker info --format '{{.ServerVersion}}' >/dev/null
bash "$script_dir/stop.sh"

if docker volume inspect "$volume" >/dev/null 2>&1; then
    docker volume rm "$volume" >/dev/null
fi

echo "SIS reset complete. Database volume removed."