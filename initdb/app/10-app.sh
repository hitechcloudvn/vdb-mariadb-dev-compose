#!/bin/bash
# Create the application schema and a TLS-only application account.
# Runs once, when the data volume is first initialised (docker-entrypoint-initdb.d).
set -euo pipefail
: "${APP_DB:=app}" "${APP_USER:=app}" "${APP_PASSWORD:?set APP_PASSWORD in .env}"

mariadb --protocol=socket -uroot -p"${MARIADB_ROOT_PASSWORD}" <<SQL
CREATE DATABASE IF NOT EXISTS \`${APP_DB}\` CHARACTER SET utf8mb4 COLLATE utf8mb4_uca1400_ai_ci;
CREATE USER IF NOT EXISTS '${APP_USER}'@'%' IDENTIFIED BY '${APP_PASSWORD}' REQUIRE SSL;
GRANT SELECT, INSERT, UPDATE, DELETE, CREATE, ALTER, INDEX, DROP, REFERENCES,
      CREATE VIEW, SHOW VIEW, TRIGGER, EXECUTE, CREATE TEMPORARY TABLES
  ON \`${APP_DB}\`.* TO '${APP_USER}'@'%';
SQL
