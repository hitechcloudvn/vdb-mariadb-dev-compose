<p align="center"><img src="docs/presentation/images/banner-en.png" alt="Local MariaDB that matches vDB: Docker Compose profiles and a small Helm chart for developing against vDB MariaDB settings"></p>

# Local MariaDB that matches vDB

**English** · [Tiếng Việt](README.vi.md)

MariaDB for your laptop with the same major versions and rules as HiTechCloud vDB MariaDB: TLS-only connections, `utf8mb4_uca1400_ai_ci`, strict `sql_mode` and a limited application account. A separate profile starts a primary with a GTID read replica so you can test read/write splitting. A minimal Helm chart does the same on a local Kubernetes cluster (kind).

> Independent project by HiTechCloud. Not an official product of, and not endorsed by, the MariaDB Foundation or MariaDB plc. MariaDB is a trademark of MariaDB plc / MariaDB Foundation.

**Showcase**: [features, flow, components](docs/presentation/SHOWCASE.md) · **Overview deck**: [PowerPoint](docs/presentation/vdb-mariadb-dev-compose-en.pptx), [PDF](docs/presentation/vdb-mariadb-dev-compose-en.pdf)

<p align="center"><img src="docs/presentation/images/features-en.png" alt="Four profiles and a chart: Three versions side by side; TLS from the first minute; Primary and replica; Vector demo; Limited application account; Helm chart for kind"></p>

## How it works

<p align="center"><img src="docs/presentation/images/flow-en.png" alt="Create certificates → Choose a profile → Start → Check → Develop"></p>

## Quick start

```sh
git clone https://github.com/hitechcloudvn/vdb-mariadb-dev-compose && cd vdb-mariadb-dev-compose
scripts/gen-certs.sh                 # local CA + server certificate in ./certs (dev only)
cp .env.example .env && $EDITOR .env # set passwords
docker compose --profile v114 up -d --wait
scripts/check.sh mariadb-114         # TLS login, plain-text login refused
mariadb -h 127.0.0.1 -P 3314 -u app -p --ssl-ca=certs/ca.pem --ssl-verify-server-cert app
```

| Profile | Service | Version | Host port |
|---|---|---|---|
| `v1011` | `mariadb-1011` | MariaDB 10.11 LTS | 3310 |
| `v114` | `mariadb-114` | MariaDB 11.4 LTS | 3314 |
| `v118` | `mariadb-118` | MariaDB 11.8 LTS + MariaDB Vector demo (`vector_demo.docs`) | 3318 |
| `replica` | `primary`, `replica` | 11.4 primary + GTID replica (TLS, read-only) | 3324, 3325 |

Ports bind to `127.0.0.1` only. Override tags/ports in `.env`.

Application DSN (only the host, port and CA change when you move to vDB):

```text
# local
mariadb://app:<password>@127.0.0.1:3314/app?ssl-ca=certs/ca.pem
# vDB MariaDB (host, port, user, CA from the customer portal https://my.hitechcloud.vn)
mariadb://<user>:<password>@<your-vdb-host>:3306/app?ssl-ca=vdb-ca.pem
```

vDB MariaDB offers 11.8 LTS, 11.4 LTS and 10.11 LTS; MariaDB Vector needs 11.8. The `v118`
profile lets you develop vector search locally; on vDB choose an 11.8 service.

## What is configured

* `conf/vdb.cnf`: `character_set_server=utf8mb4`, `collation_server=utf8mb4_uca1400_ai_ci`,
  MariaDB's default strict `sql_mode` written out, `require_secure_transport=ON`, TLS files.
  Compare with your service (`SHOW VARIABLES`) and adjust.
* `initdb/app/10-app.sh`: database `APP_DB` and account `APP_USER` with `REQUIRE SSL` and
  privileges on that database only.
* `replica` profile: binlog + GTID on the primary, a `repl` account (`REQUIRE SSL`, not
  replicated), replica connects with `MASTER_SSL=1` and verifies the primary certificate;
  `read_only=ON`. `scripts/check.sh primary replica` writes on the primary and checks the
  row, `Slave_IO/SQL_Running`, TLS and `Seconds_Behind_Master` (`MAX_LAG_SECONDS`, default 5).

## Helm chart (kind)

```sh
kind create cluster
kubectl create secret generic dev-certs --from-file=certs/ca.pem --from-file=certs/server.pem --from-file=certs/server-key.pem   # optional TLS
helm install dev charts/mariadb-dev \
  --set auth.rootPassword=... --set auth.password=... --set auth.replicationPassword=... \
  --set replica.enabled=true --set image.tag=11.4   # add --set tls.existingSecret=dev-certs for TLS
kubectl port-forward svc/dev-mariadb-dev-primary 3306
```

Development only: single replica StatefulSets, no backups, no anti-affinity.

## CI

[![CI](https://github.com/hitechcloudvn/vdb-mariadb-dev-compose/actions/workflows/ci.yml/badge.svg)](https://github.com/hitechcloudvn/vdb-mariadb-dev-compose/actions/workflows/ci.yml)

* `docker compose config` for every profile, shellcheck
* every profile is started; TLS-verified login, plain-text login refused, replication
  with lag check, MariaDB Vector query on 11.8
* `helm lint`, `helm template | kubeconform -strict` (with and without replica/TLS)

## License

Apache-2.0, see [LICENSE](LICENSE).

## Project documents

[License](LICENSE) · [Notices](NOTICE) · [Security policy](SECURITY.md) · [Contributing](CONTRIBUTING.md) · [Code of conduct](CODE_OF_CONDUCT.md) · [Support](SUPPORT.md) · [Changelog](CHANGELOG.md)
