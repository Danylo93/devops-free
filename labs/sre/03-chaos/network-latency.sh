#!/usr/bin/env bash
# Chaos: injeta latência de rede via SSH no EC2 (requer acesso ao node).
# Uso: bash network-latency.sh add <ms>   — adiciona latência
#      bash network-latency.sh remove      — remove
set -euo pipefail

ACTION="${1:?uso: $0 add <ms> | remove}"
EC2_IP="${EC2_IP:-35.172.234.57}"
SSH_KEY="${SSH_KEY:-$HOME/.ssh/k3s-key.pem}"

case "$ACTION" in
  add)
    MS="${2:?uso: $0 add <ms>}"
    echo "=== Chaos: network-latency add ${MS}ms ==="
    echo "Alvo: $EC2_IP"
    echo "→ Injetando ${MS}ms de latência na interface eth0..."
    ssh -i "$SSH_KEY" -o StrictHostKeyChecking=accept-new "ec2-user@$EC2_IP" \
      "sudo tc qdisc add dev eth0 root netem delay ${MS}ms || sudo tc qdisc change dev eth0 root netem delay ${MS}ms"
    echo "Latência aplicada. Observe o Grafana (P95 latência deve subir ~${MS}ms)."
    echo "Para remover: bash $0 remove"
    ;;
  remove)
    echo "=== Chaos: network-latency remove ==="
    ssh -i "$SSH_KEY" -o StrictHostKeyChecking=accept-new "ec2-user@$EC2_IP" \
      "sudo tc qdisc del dev eth0 root netem 2>/dev/null && echo 'Latência removida.' || echo 'Nenhuma regra ativa.'"
    ;;
  *)
    echo "Uso: $0 add <ms> | remove" >&2
    exit 1
    ;;
esac
