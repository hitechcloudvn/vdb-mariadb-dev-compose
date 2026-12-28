#!/bin/bash
# Point the replica at the primary with GTID and TLS (certificate verified).
# The application schema and account arrive through replication.
set -euo pipefail
: "${REPL_PASSWORD:?set REPL_PASSWORD in .env}" "${PRIMARY_HOST:=primary}"

mariadb --protocol=socket -uroot -p"${MARIADB_ROOT_PASSWORD}" <<SQL
CHANGE MASTER TO
  MASTER_HOST = '${PRIMARY_HOST}',
  MASTER_PORT = 3306,
  MASTER_USER = 'repl',
  MASTER_PASSWORD = '${REPL_PASSWORD}',
  MASTER_USE_GTID = slave_pos,
  MASTER_SSL = 1,
  MASTER_SSL_CA = '/etc/mysql/certs/ca.pem',
  MASTER_SSL_VERIFY_SERVER_CERT = 1,
  MASTER_CONNECT_RETRY = 5;
START SLAVE;
SQL
