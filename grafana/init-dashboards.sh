#!/bin/bash

# Grafana 대시보드 자동 import 스크립트
GRAFANA_URL="http://localhost:3000"
GRAFANA_USER="admin"
GRAFANA_PASSWORD="admin"

echo "Waiting for Grafana to start..."
until curl -s -f -o /dev/null "${GRAFANA_URL}/api/health"; do
  sleep 2
done

echo "Grafana is ready. Importing dashboards..."

# MySQL Overview Dashboard (ID: 7362)
echo "Importing MySQL Overview Dashboard (7362)..."
curl -X POST "${GRAFANA_URL}/api/dashboards/import" \
  -u "${GRAFANA_USER}:${GRAFANA_PASSWORD}" \
  -H "Content-Type: application/json" \
  -d '{
    "dashboard": {
      "id": null,
      "uid": "mysql-overview",
      "title": "MySQL Overview"
    },
    "overwrite": true,
    "inputs": [
      {
        "name": "DS_PROMETHEUS",
        "type": "datasource",
        "pluginId": "prometheus",
        "value": "Prometheus"
      }
    ],
    "folderId": 0,
    "pluginId": "prometheus"
  }' 2>/dev/null

# Spring Boot Statistics Dashboard (ID: 14430)
echo "Importing Spring Boot Statistics Dashboard (14430)..."
curl -X POST "${GRAFANA_URL}/api/dashboards/import" \
  -u "${GRAFANA_USER}:${GRAFANA_PASSWORD}" \
  -H "Content-Type: application/json" \
  -d '{
    "dashboard": {
      "id": null,
      "uid": "spring-boot-stats",
      "title": "Spring Boot Statistics"
    },
    "overwrite": true,
    "inputs": [
      {
        "name": "DS_PROMETHEUS",
        "type": "datasource",
        "pluginId": "prometheus",
        "value": "Prometheus"
      }
    ],
    "folderId": 0,
    "pluginId": "prometheus"
  }' 2>/dev/null

echo "Dashboard import completed!"
