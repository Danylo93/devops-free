# Runbook: Taxa de Erro 5xx Alta

**Alerta:** `SLOErrorBudgetFastBurn`
**Severidade:** P1 — SLO violado
**Tempo máximo de mitigação:** 1 hora

---

## Detecção

```bash
# Confirmar a taxa de erro atual
curl -s "http://35.172.234.57:30909/api/v1/query" \
  --data-urlencode 'query=job:appback_error_rate:ratio5m' | jq '.data.result[0].value[1]'

# Ver alertas ativos
curl -s http://35.172.234.57:30093/api/v2/alerts | jq '.[].labels'
```

---

## Diagnóstico rápido (árvore de decisão)

```
Erro 5xx em /api/chat?
├── SIM → Ir para Bloco A (API Claude)
└── NÃO → Erro em qual rota?
    ├── /api/health → Ir para Bloco B (pod doente)
    └── outra rota  → Ir para Bloco C (bug novo)
```

### Bloco A — Erro vindo da API Claude

```bash
# Checar se a API key está configurada
curl http://35.172.234.57/api/health | jq '.api_key_configured'

# Se false: restaurar o secret
kubectl create secret generic anthropic \
  --from-literal=api-key="$ANTHROPIC_API_KEY" \
  --dry-run=client -o yaml | kubectl apply -f -
kubectl rollout restart deploy/back

# Se true: erro pode ser rate limit ou indisponibilidade da Anthropic
# Checar status da Anthropic API: https://status.anthropic.com
```

### Bloco B — Pod doente

```bash
kubectl get pods -l app=back
# Se CrashLoop → ir para runbook pod-crashloop.md

# Se rodando mas retornando 5xx:
kubectl logs -f deploy/back --tail=50
```

### Bloco C — Bug introduzido por deploy recente

```bash
# Qual imagem está rodando?
kubectl get deploy back -o jsonpath='{.spec.template.spec.containers[0].image}'

# Ver o histórico de deploys
kubectl rollout history deploy/back

# Rollback imediato para a versão anterior
kubectl rollout undo deploy/back

# Verificar que voltou ao normal
kubectl rollout status deploy/back
curl http://35.172.234.57/api/health
```

---

## Comunicação durante o incidente

```
[P1-ATIVO] app-back com taxa de erro >X% desde HH:MM
Impacto: usuários recebem erro ao usar o chat
Status: investigando
ETA: 30min
```

Atualize a cada 15 minutos até resolver.

---

## Verificação de resolução

```promql
# No Prometheus (deve retornar próximo de 0)
job:appback_error_rate:ratio5m

# Checar que o alerta fechou
curl -s http://35.172.234.57:30093/api/v2/alerts | jq 'length'
```
