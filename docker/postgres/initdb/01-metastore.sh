#!/usr/bin/env bash
set -euo pipefail

psql -v ON_ERROR_STOP=1 --username "${POSTGRES_USER}" --dbname "${POSTGRES_DB}" <<SQL
CREATE DATABASE "${METASTORE_DB}" OWNER "${POSTGRES_USER}";
SQL

psql -v ON_ERROR_STOP=1 --username "${POSTGRES_USER}" --dbname "${METASTORE_DB}" \
  -f /opt/metastore/hive-schema-2.3.0.postgres.sql
