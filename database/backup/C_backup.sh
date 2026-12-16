#!/bin/bash
# =============================================================================
# Tac gia   : C - Bui Xuan Sang
# Muc dich  : Backup PostgreSQL dinh dang custom (.dump) bang pg_dump
#             (Dung voi pg_restore trong C_restore.sh)
# Vi du goi : bash database/backup/C_backup.sh
# =============================================================================
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "${SCRIPT_DIR}/../.." && pwd)"

if [ -f "${REPO_ROOT}/.env" ]; then
  set -a
  # shellcheck disable=SC1091
  source "${REPO_ROOT}/.env"
  set +a
fi

DB_NAME="${POSTGRES_DB:-cinema_booking}"
DB_USER="${POSTGRES_USER:-cinema_owner}"
DB_HOST="${DB_HOST:-localhost}"
DB_PORT="${DB_PORT:-5432}"
CONTAINER_NAME="${CONTAINER_NAME:-cinema-postgres}"
RETENTION_DAYS="${RETENTION_DAYS:-7}"

TIMESTAMP=$(date +"%Y%m%d_%H%M%S")
BACKUP_FILE="${SCRIPT_DIR}/${DB_NAME}_backup_${TIMESTAMP}.dump"

echo "============================================"
echo "  SAO LUU CO SO DU LIEU (pg_dump -Fc)"
echo "============================================"
echo "  Database : ${DB_NAME}"
echo "  User     : ${DB_USER}"
echo "  Output   : ${BACKUP_FILE}"
echo "--------------------------------------------"

if command -v docker >/dev/null 2>&1 && docker ps --format '{{.Names}}' | grep -qx "${CONTAINER_NAME}"; then
  docker exec -e PGPASSWORD="${POSTGRES_PASSWORD:-}" "${CONTAINER_NAME}" \
    pg_dump --username="${DB_USER}" --dbname="${DB_NAME}" \
    --format=custom --no-owner --no-privileges > "${BACKUP_FILE}"
else
  PGPASSWORD="${POSTGRES_PASSWORD:-}" pg_dump \
    --host="${DB_HOST}" \
    --port="${DB_PORT}" \
    --username="${DB_USER}" \
    --dbname="${DB_NAME}" \
    --format=custom \
    --no-owner \
    --no-privileges \
    --file="${BACKUP_FILE}"
fi

FILE_SIZE=$(du -h "${BACKUP_FILE}" | cut -f1)
echo "  [OK] Backup thanh cong! Kich thuoc: ${FILE_SIZE}"

if [ "${RETENTION_DAYS}" -gt 0 ]; then
  find "${SCRIPT_DIR}" -name "${DB_NAME}_backup_*.dump" -mtime "+${RETENTION_DAYS}" -delete 2>/dev/null || true
fi
echo "============================================"
