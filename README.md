# Практика 6. Prometheus + Grafana, метрики хоста, контейнеров и БД, алертинг в Mattermost

Выполнил: Бурыкин Владислав Владимирович, БСБО-22-25

## Структура

```
monitoring/
├── docker-compose.monitoring.yml
├── .env.example
├── prometheus/
│   ├── prometheus.yml
│   └── alerts/{nodes.yml, containers.yml}
├── grafana/
│   ├── provisioning/
│   │   ├── datasources/prometheus.yml
│   │   ├── dashboards/dashboards.yml
│   │   └── alerting/{mattermost.yml, rules.yml}
│   └── dashboards/  (1860 Node Exporter Full, 14282 cAdvisor, 9628 PostgreSQL)
└── sql/exporter_role.sql
.github/workflows/monitoring.yml
```

## 1. Стеки практик 2 и 4 запущены

```bash
docker network ls      # app_net (П-2) и сеть Mattermost (П-4)
```

Если сеть Mattermost называется иначе, указать её имя в `MATTERMOST_NETWORK`
(в `.env` и в GitHub: Settings → Secrets and variables → Actions → Variables).

## 2. Роль exporter в app-db

```bash
docker exec -i app-db psql -U app -d appdb -v pw=<PG_EXPORTER_PASSWORD> < monitoring/sql/exporter_role.sql
```

## 3. Вебхук Mattermost

Канал `ops-alerts` → Integrations → Incoming Webhooks → Add → скопировать URL вида
`http://<host>:8065/hooks/<token>`.

## 4. Запуск вручную

```bash
cp monitoring/.env.example monitoring/.env      # заполнить значения
docker run --rm --entrypoint promtool -v "$PWD/monitoring/prometheus:/etc/prometheus:ro" prom/prometheus:v2.53.0 check config /etc/prometheus/prometheus.yml
docker compose -f monitoring/docker-compose.monitoring.yml config -q
docker compose -f monitoring/docker-compose.monitoring.yml up -d
```

- Prometheus: http://<host>:9090 → Status → Targets — prometheus, node, cadvisor, postgres в UP
- Grafana: http://<host>:3000 (admin / GRAFANA_PASSWORD) → папка Monitoring, 3 дашборда
- Alerting → Contact points → Mattermost → Test — сообщение в канале

## 5. Проверка алерта

```bash
docker stop app-db      # через 1–2 мин алерт PostgresDown / TargetDown в Mattermost
docker start app-db     # сообщение Resolved
```

## 6. CI/CD

Секреты репозитория: `GRAFANA_PASSWORD`, `PG_EXPORTER_PASSWORD`, `MATTERMOST_WEBHOOK_URL`.

```bash
git checkout -b monitoring
git push origin monitoring
```

Workflow: promtool check config → promtool check rules → compose config → `up -d --remove-orphans` →
проверка, что все цели UP и в Grafana ≥ 3 дашбордов. Повторный запуск тоже завершается Success.
