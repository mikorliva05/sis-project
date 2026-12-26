#!/usr/bin/env bash
set -euo pipefail
# Use a temporary copy with separate Docker resource names.
[[ -f scripts/start.sh && -f DockerFile && -f include/validation.hpp ]] || { echo 'Run this from the SIS repository root.'; exit 1; }
sudo docker info --format '{{.ServerVersion}}'
tmp=$(mktemp -d)
tag="demo-$(openssl rand -hex 6)"
trap 'rm -rf -- "${tmp:?}"' EXIT
cp -R scripts src include .dockerignore DockerFile CMakeLists.txt "$tmp/"
cd "$tmp"
umask 077
printf 'POSTGRES_PASSWORD=%s\n' "$(openssl rand -hex 24)" > .env
sed -i -e "s/sis-postgres/$tag-postgres/g" -e "s/sis-app/$tag-app/g" -e "s/sis-network/$tag-network/g" -e "s/sis-project-app/$tag-project-app/g" scripts/*.sh
echo "Temporary resource prefix $tag"
step() { printf '\n%s\n' "$1"; if [[ ${1:-} && $mode != auto ]]; then read -r -p 'Press Enter to continue ' ; fi; }
mode=${1:-live}
sis() {
    sudo docker run --rm --network "$tag-network" --env-file .env \
        -e PGHOST="$tag-postgres" -e PGUSER=postgres -e PGDATABASE=postgres \
        -e PGCONNECT_TIMEOUT=5 --entrypoint sh "$tag-project-app:dev" \
        -c 'PGPASSWORD="$POSTGRES_PASSWORD" exec /app/build/sis "$@"' sh "$@"
}

run() { printf '\n$ %s\n' "$*"; "$@"; }
check() {
  local expected=$1 match=$2 rc=0 output
  shift 2
  printf '\n$ sis %s\n' "$*"
  output=$(sis "$@" 2>&1) || rc=$?
  printf '%s\nExit code %s\n' "$output" "$rc"
  if [[ $rc != "$expected" || "$output" != *"$match"* ]]; then
    echo "Unexpected result. Stopping the demo." >&2
    exit 1
  fi
}
step '1. Start twice and check connectivity'
run sudo ./scripts/start.sh
run sudo ./scripts/start.sh
run sudo ./scripts/status.sh
check 0 'connection_ok: 1' db-check
check 0 'No students found.' list
step '2. Add and list a student'
check 0 'Student 1001 added.' add --id 1001 --name Ali --surname Yilmaz --dept CSE --email ali@example.com
check 0 $'1001\tAli\tYilmaz\tCSE\tali@example.com' list
step '3. Update only the email address'
check 0 'Student 1001 updated.' update --id 1001 --email ali.updated@example.com
row=$'1001\tAli\tYilmaz\tCSE\tali.updated@example.com'
check 0 "$row" list
step '4. Reject a duplicate student ID'
check 1 'Database operation failed' add --id 1001 --name Ece --surname Kaya --dept EE --email ece@example.com
check 0 "$row" list
step '5. Recreate the database container and verify the same row'
run sudo ./scripts/stop.sh
run sudo docker volume inspect --format '{{.Name}}' "$tag-postgres-data"
run sudo ./scripts/start.sh
check 0 "$row" list
step '6. Delete the record and check missing and invalid IDs'
check 0 'Student 1001 deleted.' delete --id 1001
check 0 'No students found.' list
check 1 'Student 1001 not found.' delete --id 1001
check 2 'Student ID must be a positive integer.' delete --id 0
step '7. Remove only the temporary demo resources'
run sudo ./scripts/reset.sh
sudo docker image rm "$tag-project-app:dev" >/dev/null
echo 'Demo complete.'
