#!/usr/bin/env bash
# Check the MariaDB Vector demo on the v118 profile: nearest neighbours of [1,0,0].
# usage: scripts/check-vector.sh [service]   (default: mariadb-118)
set -euo pipefail
cd "$(dirname "$0")/.."
# shellcheck disable=SC1091
source .env
service="${1:-mariadb-118}"

result="$(docker compose exec -T -e MYSQL_PWD="$MARIADB_ROOT_PASSWORD" "$service" \
  mariadb --protocol=socket -uroot --batch --skip-column-names -e \
  "SELECT title FROM vector_demo.docs
   ORDER BY VEC_DISTANCE_COSINE(embedding, VEC_FromText('[1,0,0]')) LIMIT 2" | paste -sd,)"
echo "nearest: ${result}"
[[ "$result" == "Hà Nội,Hải Phòng" ]] || { echo "FAIL: unexpected order"; exit 1; }
echo "OK   MariaDB Vector works"
