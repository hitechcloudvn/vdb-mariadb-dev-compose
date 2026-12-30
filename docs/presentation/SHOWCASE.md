<p align="center"><img src="images/banner-en.png" alt="Local MariaDB that matches vDB"></p>

# Local MariaDB that matches vDB: showcase

**English** · [Tiếng Việt](SHOWCASE.vi.md) · [Back to README](../../README.md)

Docker Compose profiles and a small Helm chart for developing against vDB MariaDB settings.

Download: [PowerPoint](vdb-mariadb-dev-compose-en.pptx) · [PDF](vdb-mariadb-dev-compose-en.pdf)

## Your laptop should fail the way production does

| Before | With this project |
| --- | --- |
| The app connects locally without TLS, then fails on the service | The local server also refuses plain-text connections |
| Read/write splitting is first tried in production | The replica profile gives a primary and a read-only GTID replica |
| Moving to vDB means rewriting the configuration | Same DSN format: change host, port, user, password and CA |

## Four profiles and a chart

<img src="images/features-en.png" alt="Three versions side by side; TLS from the first minute; Primary and replica; Vector demo; Limited application account; Helm chart for kind">

## From clone to a checked connection

<img src="images/flow-en.png" alt="Create certificates → Choose a profile → Start → Check → Develop">

## What is in the repository

| Part | What it does |
| --- | --- |
| compose.yaml | Services and profiles, ports on 127.0.0.1 only |
| conf/vdb.cnf | Charset, collation, sql_mode and TLS settings |
| initdb/ | Application account, replication user, vector demo data |
| scripts/ | Certificates, TLS and replication checks, vector check |
| charts/mariadb-dev | Helm chart for a local kind cluster |

## Start a local server

1. Run scripts/gen-certs.sh and copy .env.example to .env
2. Start one profile with docker compose
3. Run scripts/check.sh, then use the DSN in your application

```bash
git clone \
  https://github.com/hitechcloudvn/vdb-mariadb-dev-compose
cd vdb-mariadb-dev-compose
scripts/gen-certs.sh
cp .env.example .env    # set your own passwords
docker compose --profile v114 up -d --wait
scripts/check.sh mariadb-114
mariadb -h 127.0.0.1 -P 3314 -u app -p \
  --ssl-ca=certs/ca.pem --ssl-verify-server-cert app
```

## For development only

- **Not a production setup.** No backups and no HA. The chart runs single-replica StatefulSets without anti-affinity
- **Settings can differ.** Compare conf/vdb.cnf with SHOW VARIABLES on your own service
- **Vector search needs 11.8.** Use the v118 profile locally and an 11.8 service on vDB

## Deck preview

[<img src="images/deck-en.png" alt="Deck preview">](vdb-mariadb-dev-compose-en.pdf)
