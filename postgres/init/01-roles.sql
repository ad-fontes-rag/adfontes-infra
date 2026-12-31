\set ON_ERROR_STOP on
\getenv app_password ADFONTES_DB_PASSWORD
\getenv migration_password ADFONTES_MIGRATION_PASSWORD
CREATE EXTENSION vector;
REVOKE ALL ON DATABASE adfontes FROM PUBLIC;
REVOKE ALL ON SCHEMA public FROM PUBLIC;
CREATE ROLE adfontes_app LOGIN PASSWORD :'app_password';
CREATE ROLE adfontes_migration LOGIN PASSWORD :'migration_password';
GRANT CONNECT ON DATABASE adfontes TO adfontes_app, adfontes_migration;
GRANT USAGE ON SCHEMA public TO adfontes_app;
GRANT USAGE, CREATE ON SCHEMA public TO adfontes_migration;
