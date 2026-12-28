#!/usr/bin/env bash
# Smoke-test a running profile: TLS-verified login as the app user, TLS-only enforcement,
# and (replica profile) replication health and lag.
# usage: scripts/check.sh <service> [replica-service]
#   scripts/check.sh mariadb-114
#   scripts/check.sh primary replica
# Reads APP_* / MARIADB_ROOT_PASSWORD from .env. Uses the client inside the container.
set -euo pipefail
cd "$(dirname "$0")/.."
# shellcheck disable=SC1091
source .env

service="${1:?usage: check.sh SERVICE [REPLICA]}"
replica="${2:-}"
max_lag="${MAX_LAG_SECONDS:-5}"

raw_client() { # raw_client SERVICE USER PASSWORD [mariadb args...]  (TLS verified)
  local svc=$1 user=$2 pw=$3
  shift 3
  docker compose exec -T -e MYSQL_PWD="$pw" "$svc" mariadb --host="$svc" --user="$user" \
    --ssl-ca=/etc/mysql/certs/ca.pem --ssl-verify-server-cert "$@"
}

client() { # client SERVICE USER PASSWORD [mariadb args...]  (values only, no headers)
  raw_client "$@" --batch --skip-column-names
}

echo "== $service: TLS login as ${APP_USER}"
cipher="$(client "$service" "$APP_USER" "$APP_PASSWORD" -e "SHOW STATUS LIKE 'Ssl_cipher'" | cut -f2)"
[[ -n "$cipher" ]] || { echo "FAIL: no TLS cipher"; exit 1; }
echo "OK   cipher=${cipher}"
client "$service" "$APP_USER" "$APP_PASSWORD" -e "SELECT VERSION(), @@character_set_server, @@collation_server"

echo "== $service: non-TLS TCP login must fail"
if docker compose exec -T -e MYSQL_PWD="$APP_PASSWORD" "$service" mariadb --host="$service" \
  --user="$APP_USER" --skip-ssl -e "SELECT 1" >/dev/null 2>&1; then
  echo "FAIL: plain-text login succeeded"
  exit 1
fi
echo "OK   rejected"

if [[ -n "$replica" ]]; then
  echo "== replication ${service} -> ${replica}"
  marker="check-$(date +%s)-$RANDOM"
  client "$service" "$APP_USER" "$APP_PASSWORD" "$APP_DB" -e \
    "CREATE TABLE IF NOT EXISTS repl_check (id INT AUTO_INCREMENT PRIMARY KEY, marker VARCHAR(64));
     INSERT INTO repl_check (marker) VALUES ('${marker}')"
  for _ in $(seq 1 30); do
    found="$(client "$replica" root "$MARIADB_ROOT_PASSWORD" -e \
      "SELECT COUNT(*) FROM \`${APP_DB}\`.repl_check WHERE marker='${marker}'" 2>/dev/null || echo 0)"
    [[ "$found" == "1" ]] && break
    sleep 1
  done
  [[ "${found:-0}" == "1" ]] || { echo "FAIL: row did not replicate"; exit 1; }
  status="$(raw_client "$replica" root "$MARIADB_ROOT_PASSWORD" --vertical -e "SHOW SLAVE STATUS")"
  field() { awk -v k="$1" -F': ' '{ gsub(/^ +/, "", $1) } $1 == k { print $2 }' <<<"$status"; }
  io="$(field Slave_IO_Running)" sql="$(field Slave_SQL_Running)"
  lag="$(field Seconds_Behind_Master)" ssl="$(field Master_SSL_Allowed)"
  echo "IO=${io} SQL=${sql} lag=${lag}s ssl=${ssl}"
  [[ "$io" == "Yes" && "$sql" == "Yes" && "$ssl" == "Yes" ]] || { echo "FAIL: replication not healthy"; exit 1; }
  [[ "$lag" =~ ^[0-9]+$ && "$lag" -le "$max_lag" ]] || { echo "FAIL: lag ${lag} > ${max_lag}"; exit 1; }
  echo "OK   replicated, lag ${lag}s"
fi
echo "ALL CHECKS PASSED"
