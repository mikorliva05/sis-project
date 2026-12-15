#!/usr/bin/env bash
set -euo pipefail

if [[ $# -ne 1 || -z "$1" ]]; then
    echo "Usage: $0 DOCKER_HUB_USERNAME" >&2
    exit 2
fi

local_image="sis-project-app:dev"
repository="$1/sis-project-app"

if ! docker image inspect "$local_image" >/dev/null; then
    echo "Build $local_image with scripts/start.sh before publishing." >&2
    exit 1
fi

for tag in v1.0 latest; do
    docker image tag "$local_image" "$repository:$tag"
    docker image push "$repository:$tag"
done