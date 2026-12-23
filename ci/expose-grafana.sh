#!/usr/bin/env bash
set -euo pipefail
grafana_service=$(kubectl -n "$PATHNEX_MONITORING_NAMESPACE" get service lab-grafana -o json)
printf '%s\n' "$grafana_service" |
  jq -e --argjson node_port "$PATHNEX_GRAFANA_NODE_PORT" '
    select((.spec.selector | length) > 0)
    | {
        apiVersion: "v1",
        kind: "Service",
        metadata: {name: "pathnex-grafana-nodeport"},
        spec: {
          type: "NodePort",
          selector: .spec.selector,
          ports: [(.spec.ports[0] | {name, port, targetPort, protocol} + {nodePort: $node_port})]
        }
      }' |
  kubectl -n "$PATHNEX_MONITORING_NAMESPACE" apply -f -
sh ci/pathnex-allow-nodeport.sh Grafana "$PATHNEX_GRAFANA_NODE_PORT" "${PATHNEX_GRAFANA_SOURCE_CIDR:-}"
kubectl -n "$PATHNEX_MONITORING_NAMESPACE" get service pathnex-grafana-nodeport
kubectl get nodes -o wide
printf 'Grafana URL: http://<reachable-node-ip>:%s\n' "$PATHNEX_GRAFANA_NODE_PORT"
