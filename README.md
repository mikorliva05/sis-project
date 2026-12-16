# Student Information System

SIS is a C++17 command-line application for managing student records in PostgreSQL. It supports adding, listing, updating, and deleting students. The application uses libpqxx for database access and CMake for builds.

## Architecture

- The application runs in the `sis-project-app:dev` Docker image.
- The `sis-postgres` container runs the official `postgres:latest` image.
- The application reaches PostgreSQL by container name on the `sis-network` Docker bridge network.
- PostgreSQL stores its data in the `sis-postgres-data` named volume.

## Docker Hub

The application image is available on [Docker Hub](https://hub.docker.com/r/denizmercan/sis-project-app). It is published for `linux/amd64` with the `v1.0` and `latest` tags.

```bash
docker pull denizmercan/sis-project-app:v1.0
```

## Getting started

Follow [INSTALL.md](INSTALL.md) to configure and start SIS. See [MANUAL.md](MANUAL.md) for the command reference, examples, and publishing instructions.

## Testing

Run these commands from the repository root. The Docker integration suite uses its own temporary PostgreSQL container and network.

```bash
cmake -S . -B build -DBUILD_TESTING=ON
cmake --build build
ctest --test-dir build --output-on-failure
sudo bash tests/integration.sh
shellcheck scripts/*.sh
```

GitHub Actions builds the application and runs the unit and integration tests on pull requests targeting `develop` or `main` and on pushes to those branches.

## License

This project is distributed under the [MIT License](LICENSE).
