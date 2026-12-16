# User Manual

Run the examples from the repository root after completing [INSTALL.md](INSTALL.md).

## Run SIS commands

Paste this helper into Bash. It is available for the current terminal session.

```bash
sis() {
    sudo docker run --rm --network sis-network --env-file .env \
        -e PGHOST=sis-postgres -e PGUSER=postgres -e PGDATABASE=postgres \
        -e PGCONNECT_TIMEOUT=5 --entrypoint sh sis-project-app:dev \
        -c 'PGPASSWORD="$POSTGRES_PASSWORD" exec /app/build/sis "$@"' sh "$@"
}
```

## Manage student records

```bash
sis db-check
sis add --id 1001 --name Ali --surname Yilmaz --dept CSE --email ali@example.com
sis list
sis update --id 1001 --email ali.updated@example.com
sis list
sis delete --id 1001
sis list
```

Student IDs must be positive integers. An update requires an ID and at least one field. Quote values containing spaces, such as `--dept "Computer Science"`. Student lists and success messages go to standard output. Logs and error messages go to standard error.

## Manage the containers

| Command | Effect |
| --- | --- |
| `sudo ./scripts/start.sh` | Starts PostgreSQL, builds the application image, and checks the database connection. |
| `sudo ./scripts/status.sh` | Shows the status of the project containers, network, and volume. |
| `sudo ./scripts/stop.sh` | Removes the project containers and network while preserving student records. |
| `sudo ./scripts/reset.sh` | Removes the project containers, network, and database volume. This deletes all student records. |

## Publish the application image

After building the release version with `start.sh`, sign in to Docker Hub and run `push.sh`. Replace `YOUR_DOCKER_HUB_USERNAME` with your Docker Hub username.

```bash
sudo docker login
sudo ./scripts/push.sh YOUR_DOCKER_HUB_USERNAME
```

The script publishes the `v1.0` and `latest` tags.
