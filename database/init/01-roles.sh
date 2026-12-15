#!/bin/bash
# =============================================================================
# Khoi tao cac role CSDL cho he thong dat ve xem phim (chay khi DB khoi tao lan dau)
# Tac gia: C - Bui Xuan Sang
# Luu y: Quyen chi tiet tung bang va view bao mat duoc ap dung sau migration
#        bang file database/security/C_roles_grants.sql
# =============================================================================
set -e

psql -v ON_ERROR_STOP=1 --username "$POSTGRES_USER" --dbname "$POSTGRES_DB" <<-EOSQL
REVOKE ALL ON SCHEMA public FROM PUBLIC;

-- Tao 4 role dang nhap (khong phai superuser): 3 role nghiep vu + role_app cho backend
CREATE ROLE role_admin LOGIN PASSWORD '$ROLE_ADMIN_PASSWORD' NOSUPERUSER NOCREATEDB NOCREATEROLE;
CREATE ROLE role_nhan_vien LOGIN PASSWORD '$ROLE_STAFF_PASSWORD' NOSUPERUSER NOCREATEDB NOCREATEROLE;
CREATE ROLE role_khach_hang LOGIN PASSWORD '$ROLE_CUSTOMER_PASSWORD' NOSUPERUSER NOCREATEDB NOCREATEROLE;
CREATE ROLE role_app LOGIN PASSWORD '$ROLE_APP_PASSWORD' NOSUPERUSER NOCREATEDB NOCREATEROLE;

-- Quyen ket noi DB va su dung schema public
GRANT CONNECT ON DATABASE "$POSTGRES_DB" TO role_admin, role_nhan_vien, role_khach_hang, role_app;
GRANT USAGE ON SCHEMA public TO role_admin, role_nhan_vien, role_khach_hang, role_app;

-- Quyen mac dinh cho role_admin va role_app (non-superuser dung cho backend)
-- role_nhan_vien va role_khach_hang duoc cap quyen toi thieu trong C_roles_grants.sql
ALTER DEFAULT PRIVILEGES IN SCHEMA public GRANT SELECT, INSERT, UPDATE, DELETE ON TABLES TO role_admin, role_app;
ALTER DEFAULT PRIVILEGES IN SCHEMA public GRANT USAGE, SELECT ON SEQUENCES TO role_admin, role_app;
EOSQL
