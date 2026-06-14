#!/usr/bin/env bash
# Executa o comando passado com até N tentativas (útil para apply com rate limits).
# Uso: ./retry.sh 3 terraform apply -auto-approve

set -euo pipefail

MAX=${1:-3}
shift
COUNT=0

until "$@"; do
  COUNT=$((COUNT + 1))
  if [ "$COUNT" -ge "$MAX" ]; then
    echo "Falhou após $MAX tentativas: $*" >&2
    exit 1
  fi
  WAIT=$((COUNT * 10))
  echo "Tentativa $COUNT falhou. Aguardando ${WAIT}s..." >&2
  sleep "$WAIT"
done
