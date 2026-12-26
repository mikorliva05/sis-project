# SIS live demo

[Presentation slides](SIS.pdf) cover the architecture, development history and test results for [issue #24](https://github.com/mikorliva05/sis-project/issues/24).

## Run on Ubuntu

Use Bash, OpenSSL and a running Docker Engine with sudo access. The first build needs network access to Docker Hub and Ubuntu package mirrors. Run from the repository root.

```bash
bash demo/demo.sh auto
```

For the presentation, run `bash demo/demo.sh` and press Enter between steps.
The script copies the build files and lifecycle scripts to a temporary directory, generates a database password and substitutes a random prefix for the Docker resource names. It leaves the project's usual database volume alone.

## Walkthrough

1. Run startup twice. Check for `connection_ok: 1` and an empty list.
2. Add Ali Yilmaz with ID 1001 and list the record.
3. Update only the email address to `ali.updated@example.com`.
4. Try to insert another student with ID 1001. Expect exit code 1 and verify that the original row is unchanged.
5. Stop the containers, inspect the named volume and restart. Look for the updated email in the new listing.
6. Delete the student and confirm the list is empty. Repeating the deletion returns 1. An ID of zero returns 2.
7. Reset the temporary demo environment and remove its application image.

An interrupted run may leave Docker resources with the prefix printed at startup. Inspect those resources before cleanup. Running the repository's regular reset script would delete the project's normal database volume.

## Discussion

**Why can the application container be absent?** Each CLI invocation runs in a short-lived container. Docker removes it after the command exits.

**Why run both readiness and connection checks?** `pg_isready` checks whether PostgreSQL accepts connections. The application then runs `SELECT 1` using its own configuration over the private bridge network.

**What protects the record?** PostgreSQL rejects duplicate primary keys. An uncommitted libpqxx transaction rolls back when it goes out of scope. The named volume preserves committed data across container replacement.

**What does CI cover?** CTest runs 11 validation checks. The Docker integration suite checks 10 cases in a temporary database. The live demo also checks repeated startup and persistence after container replacement.
