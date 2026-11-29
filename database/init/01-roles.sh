#!/bin/bash
set -e
psql -v ON_ERROR_STOP=1 --username "$POSTGRES_USER" --dbname "$POSTGRES_DB" <<-EOSQL
REVOKE ALL ON SCHEMA public FROM PUBLIC;

CREATE ROLE role_admin LOGIN PASSWORD '$ROLE_ADMIN_PASSWORD';
CREATE ROLE role_nhan_vien LOGIN PASSWORD '$ROLE_STAFF_PASSWORD';
CREATE ROLE role_khach_hang LOGIN PASSWORD '$ROLE_CUSTOMER_PASSWORD';
CREATE ROLE role_app LOGIN PASSWORD '$ROLE_APP_PASSWORD';

GRANT CONNECT ON DATABASE "$POSTGRES_DB" TO role_admin, role_nhan_vien, role_khach_hang, role_app;
GRANT USAGE ON SCHEMA public TO role_admin, role_nhan_vien, role_khach_hang, role_app;
EOSQL