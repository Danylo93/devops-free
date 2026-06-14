# Módulo 01 — Observabilidade

> "Você não pode melhorar o que não consegue medir." — Peter Drucker

## O que é observabilidade?

Observabilidade é a capacidade de entender o estado interno de um sistema
a partir de suas saídas externas. Os três pilares:

| Pilar | O que é | Ferramenta aqui |
|-------|---------|----------------|
| Métricas | Valores numéricos ao longo do tempo | Prometheus |
| Logs | Eventos textuais com timestamp | `kubectl logs` |
| Traces | Caminho de uma requisição pelo sistema | (fora do escopo deste lab) |

## A metodologia RED

Para serviços web, o Google SRE usa o framework **RED**:

- **R**ate — quantas requisições por segundo?
- **E**rrors — qual % está falhando?
- **D**uration — quanto tempo cada requisição demora?

Todas as queries PromQL deste lab são variações de RED.

---

## Hands-on: Explorando o Prometheus

### 1. Confirmar que o scraping está funcionando

Acesse: `http://35.172.234.57:30909/targets`

Você deve ver `app-back` com status **UP**.

### 2. Queries básicas no Prometheus UI

```promql
# Todas as métricas do app-back
{job="app-back"}

# [RATE] Requisições por segundo (últimos 5 min)
rate(appback_http_requests_total[5m])

# [ERRORS] Taxa de erro (5xx)
sum(rate(appback_http_requests_total{status=~"5.."}[5m]))
/
sum(rate(appback_http_requests_total[5m]))

# [DURATION] Latência P95
histogram_quantile(0.95, rate(appback_http_request_duration_seconds_bucket[5m]))

# Memória usada pelo processo
appback_process_resident_memory_bytes / 1024 / 1024   -- em MB

# Uptime do processo
time() - appback_process_start_time_seconds
```

### 3. Explorando o Grafana

Acesse `http://35.172.234.57:30300` (admin / devops-free).

O dashboard **devops-free — SLO Dashboard** já vem pré-carregado. Explore:

- Painel "Availability SLO (30d)": mostra a disponibilidade acumulada
- Painel "Error Budget Restante": quanto do seu budget de falhas você ainda tem
- Painel "P50 / P95 / P99": a distribuição de latência das suas requisições

---

## Exercícios

**[FÁCIL]** No Prometheus UI, escreva uma query que mostre o número total de
requisições de cada rota (`path`) desde que o servidor subiu.
```
Dica: use sum(...) by (path)
```

**[MÉDIO]** Crie um novo painel no Grafana com um Heatmap da distribuição de
latência (use `appback_http_request_duration_seconds_bucket`).

**[DIFÍCIL]** O Prometheus coleta métricas do kubelet (cAdvisor). Escreva uma
query que mostre o uso de CPU (em mcores) de cada container no namespace `default`.
```
Dica: rate(container_cpu_usage_seconds_total{namespace="default"}[5m]) * 1000
```

---

## O que acontece quando não há tráfego?

Sem requisições, `rate()` retorna 0 ou `no data`. Para gerar tráfego artificial:

```bash
# Gerar 50 requisições de health check
for i in $(seq 1 50); do
  curl -s http://35.172.234.57/api/health > /dev/null
done

# Ou use k6 (veja labs/sre/04-loadtest/)
k6 run --env BASE_URL=http://35.172.234.57 labs/sre/04-loadtest/smoke.js
```
