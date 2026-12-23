#!/usr/bin/env bash
set -euo pipefail
# Probe from inside the cluster without opening public ingress.
kubectl get --raw '/api/v1/namespaces/pathnex/services/http:pathnex:http/proxy/readyz' | jq -e '.status == "ok"'
kubectl get --raw '/api/v1/namespaces/pathnex-monitoring/services/http:lab-grafana:service/proxy/api/health' | jq -e '.database == "ok"'
