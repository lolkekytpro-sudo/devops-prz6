-- Выполнить в app-db (Практика №2):
--   docker exec -i app-db psql -U app -d appdb -v pw=<PG_EXPORTER_PASSWORD> < monitoring/sql/exporter_role.sql
-- Роль только читает статистику pg_stat_*, изменять данные не может
CREATE ROLE exporter WITH LOGIN PASSWORD :'pw';
GRANT CONNECT ON DATABASE appdb TO exporter;
GRANT pg_read_all_stats TO exporter;
