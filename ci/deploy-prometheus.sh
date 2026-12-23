#!/usr/bin/env bash
set -euo pipefail
helm upgrade --install pathnex-monitoring \
  oci://ghcr.io/prometheus-community/charts/kube-prometheus-stack --version 93.8.0 \
  --namespace "$PATHNEX_MONITORING_NAMESPACE" --create-namespace \
  -f deploy/prometheus/values.yaml --atomic --timeout 12m
