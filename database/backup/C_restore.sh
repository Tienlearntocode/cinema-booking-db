#!/bin/bash
# =============================================================================
# Tac gia   : C - Bui Xuan Sang
# Muc dich  : Phuc hoi (Restore) PostgreSQL tu file .dump bang pg_restore
# Vi du goi : bash database/backup/C_restore.sh cinema_booking_backup_xxx.dump
# =============================================================================
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "${SCRIPT_DIR}/../.." && pwd)"

if [ $# -lt 1 ]; then
  echo "Su dung: bash database/backup/C_restore.sh <file_backup.dump> [--force]"
  echo ""
  echo "Cac file backup co san:"
  ls -lh "${SCRIPT_DIR}"/*.dump 2>/dev/null || echo "  (Chua co file .dump nao)"
  exit 1
fi

BACKUP_FILE="$1"
FORCE="${2:-}"

if [ ! -f "${BACKUP_FILE}" ]; then
  if [ -f "${SCRIPT_DIR}/${BACKUP_FILE}" ]; then
    BACKUP_FILE="${SCRIPT_DIR}/${BACKUP_FILE}"
  else
    echo "[LOI] Khong tim thay file: ${BACKUP_FILE}"
    exit 1
  fi
fi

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

echo "============================================"
echo "  PHUC HOI CO SO DU LIEU (pg_restore)"
echo "============================================"
echo "  Database : ${DB_NAME}"
echo "  User     : ${DB_USER}"
echo "  File     : ${BACKUP_FILE}"
echo "--------------------------------------------"

if [ "${FORCE}" != "--force" ]; then
  read -r -p "  CANH BAO: Ghi de du lieu hien tai? Nhap 'yes' de tiep tuc: " CONFIRM
  if [ "${CONFIRM}" != "yes" ]; then
    echo "  Da huy thao tac restore."
    exit 0
  fi
fi

if command -v docker >/dev/null 2>&1 && docker ps --format '{{.Names}}' | grep -qx "${CONTAINER_NAME}"; then
  docker exec -i -e PGPASSWORD="${POSTGRES_PASSWORD:-}" "${CONTAINER_NAME}" \
    pg_restore --username="${DB_USER}" --dbname="${DB_NAME}" \
    --clean --if-exists --no-owner --no-privileges --single-transaction < "${BACKUP_FILE}"
else
  PGPASSWORD="${POSTGRES_PASSWORD:-}" pg_restore \
    --host="${DB_HOST}" \
    --port="${DB_PORT}" \
    --username="${DB_USER}" \
    --dbname="${DB_NAME}" \
    --clean \
    --if-exists \
    --no-owner \
    --no-privileges \
    --single-transaction \
    "${BACKUP_FILE}"
fi

echo "  [OK] Phuc hoi hoan tat!"
echo "  Goi y: Chay lai database/security/C_roles_grants.sql de dong bo phan quyen cho cac role."
echo "============================================"
