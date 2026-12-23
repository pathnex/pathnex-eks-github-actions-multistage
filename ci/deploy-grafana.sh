#!/usr/bin/env bash
set -euo pipefail
helm upgrade --install grafana oci://ghcr.io/grafana-community/helm-charts/grafana \
  --version 14.5.0 --namespace "$PATHNEX_MONITORING_NAMESPACE" \
  -f deploy/grafana/values.yaml --atomic --timeout 8m
