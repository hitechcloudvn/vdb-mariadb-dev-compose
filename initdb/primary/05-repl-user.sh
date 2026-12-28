#!/bin/bash
# Replication account on the primary (not written to the binlog, so it is not replicated).
set -euo pipefail
: "${REPL_PASSWORD:?set REPL_PASSWORD in .env}"

mariadb --protocol=socket -uroot -p"${MARIADB_ROOT_PASSWORD}" <<SQL
SET SESSION sql_log_bin = 0;
CREATE USER IF NOT EXISTS 'repl'@'%' IDENTIFIED BY '${REPL_PASSWORD}' REQUIRE SSL;
GRANT REPLICATION SLAVE ON *.* TO 'repl'@'%';
SQL
