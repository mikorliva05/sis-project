# Installation

## Requirements

- Ubuntu with Bash, Git, and a running Docker Engine.
- Network access to Docker Hub and the Ubuntu package mirrors for the first Docker build.
- For local C++ builds and unit tests, install `g++`, `make`, `cmake`, `pkg-config`, and `libpqxx-dev`.
- Install `shellcheck` to check the Bash scripts and `openssl` to run the integration suite.

## Configure the project

Clone the repository and run the remaining commands from its root.

```bash
git clone https://github.com/mikorliva05/sis-project.git
cd sis-project
```

Create the environment file if it is missing.

```bash
if [[ ! -f .env ]]; then
    cp .env.example .env
    chmod 600 .env
fi
```

Open `.env` and replace the `POSTGRES_PASSWORD` placeholder with a strong local password before the first startup. Keep `.env` out of version control. PostgreSQL uses this setting when it initializes a new data volume.

## Start and verify

```bash
sudo ./scripts/start.sh
sudo ./scripts/status.sh
```

`start.sh` prepares the network and volume, starts PostgreSQL, waits for it to accept connections, builds the application from `DockerFile`, and runs `db-check`. A successful run prints `connection_ok: 1`. The application container exits after the check, so `status.sh` can report `sis-app` as absent while PostgreSQL is running.

Run `sudo ./scripts/stop.sh` to stop the system and preserve the database volume. See [MANUAL.md](MANUAL.md) for the CRUD commands and lifecycle scripts.
