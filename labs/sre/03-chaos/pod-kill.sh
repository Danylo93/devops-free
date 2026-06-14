#!/usr/bin/env bash
# Chaos: mata o pod de um deployment e mede tempo de recovery.
# Uso: bash pod-kill.sh <deployment> [namespace]
set -euo pipefail

DEPLOY="${1:?uso: $0 <deployment> [namespace]}"
NS="${2:-default}"

echo "=== Chaos: pod-kill ==="
echo "Target:    deploy/$DEPLOY (ns=$NS)"
echo "Timestamp: $(date -u +%Y-%m-%dT%H:%M:%SZ)"
echo ""

# Captura o pod atual
POD=$(kubectl get pod -n "$NS" -l "app=$DEPLOY" -o jsonpath='{.items[0].metadata.name}')
echo "Pod atual: $POD"

# Snapshot do estado antes
BEFORE=$(kubectl get deploy "$DEPLOY" -n "$NS" -o jsonpath='{.status.readyReplicas}')
echo "Réplicas ready antes: $BEFORE"
echo ""
echo "→ Deletando pod em 3s... (Ctrl+C para cancelar)"
sleep 3

START=$(date +%s)
kubectl delete pod "$POD" -n "$NS"
echo "Pod deletado às: $(date -u +%H:%M:%SZ)"

# Aguarda recovery
echo ""
echo "Aguardando recovery..."
until kubectl get deploy "$DEPLOY" -n "$NS" -o jsonpath='{.status.readyReplicas}' 2>/dev/null | grep -q "^${BEFORE}$"; do
  printf "."
  sleep 1
done

END=$(date +%s)
ELAPSED=$((END - START))

echo ""
echo "=== Recovery ==="
echo "Tempo de recovery: ${ELAPSED}s"
kubectl get pods -n "$NS" -l "app=$DEPLOY"

echo ""
echo "=== Checklist pós-experimento ==="
echo "[ ] Grafana mostrou spike no error rate?"
echo "[ ] Alert SLOErrorBudgetFastBurn foi disparado?"
echo "[ ] Recovery em < 30s? (atual: ${ELAPSED}s)"
echo "[ ] Registrou no Diário de Experimentos?"
