#!/usr/bin/env bash
set -euo pipefail

project_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
network="sis-integration-$$"
database="sis-integration-db-$$"
image="sis-project-app:integration"
password="$(openssl rand -hex 24)"

cleanup() {
    docker rm -fv "$database" >/dev/null 2>&1 || true
    docker network rm "$network" >/dev/null 2>&1 || true
}
trap cleanup EXIT

docker build -f "$project_dir/DockerFile" -t "$image" "$project_dir"
docker network create "$network" >/dev/null
docker run -d --name "$database" --network "$network" \
    -e "POSTGRES_PASSWORD=$password" postgres:latest >/dev/null

ready=false
for ((attempt = 1; attempt <= 30; attempt++)); do
    if docker exec "$database" pg_isready -h 127.0.0.1 -U postgres >/dev/null 2>&1; then
        ready=true
        break
    fi
    sleep 1
done

if [[ "$ready" != true ]]; then
    docker logs --tail 30 "$database" >&2
    echo "Test database did not become ready." >&2
    exit 1
fi

run_sis() {
    docker run --rm --network "$network" \
        -e "PGHOST=$database" -e PGUSER=postgres -e PGDATABASE=postgres \
        -e PGCONNECT_TIMEOUT=5 -e "PGPASSWORD=$password" \
        "$image" "$@"
}

check() {
    local expected_status="$1" expected_text="$2"
    shift 2

    local output status=0
    output="$(run_sis "$@" 2>&1)" || status=$?

    if [[ "$status" != "$expected_status" || "$output" != *"$expected_text"* ]]; then
        printf 'FAIL: %s\nExpected exit %s and output containing: %s\nGot exit %s:\n%s\n' \
            "$*" "$expected_status" "$expected_text" "$status" "$output" >&2
        exit 1
    fi
    printf 'PASS: %s\n' "$*"
}

check 0 "connection_ok: 1" db-check
check 0 "No students found." list
check 0 "Student 1001 added." \
    add --id 1001 --name Ali --surname Yilmaz --dept CSE --email ali@example.com
check 0 $'1001\tAli\tYilmaz\tCSE\tali@example.com' list
check 0 "Student 1001 updated." update --id 1001 --email ali.updated@example.com
check 0 $'1001\tAli\tYilmaz\tCSE\tali.updated@example.com' list
check 0 "Student 1001 deleted." delete --id 1001
check 0 "No students found." list
check 1 "Student 1001 not found." delete --id 1001
check 2 "Student ID must be a positive integer." delete --id 0

echo "All 10 integration checks passed."
