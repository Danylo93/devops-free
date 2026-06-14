# Módulo 02 — SLO e Error Budget

## Conceitos

```
SLI (Service Level Indicator)
  └─ Métrica que representa a qualidade do serviço.
     Exemplo: "% de requisições que retornam HTTP 2xx"

SLO (Service Level Objective)
  └─ Meta numérica para um SLI.
     Exemplo: "99,5% de disponibilidade nos últimos 30 dias"

Error Budget
  └─ Quanto do SLO você pode "gastar" em falhas.
     Exemplo: SLO 99,5% → budget = 0,5% → em 30 dias = ~3,6 horas de indisponibilidade
```

## Nossos SLOs (ver `definitions.yaml`)

| Serviço | SLI | SLO | Window |
|---------|-----|-----|--------|
| `/api/chat` | Availability (non-5xx) | 99,5% | 30 dias |
| `/api/chat` | Latência P95 | ≤ 30s | 7 dias |
| `/api/health` | Availability | 99,9% | 30 dias |

> **Por que 30s para latência?** O `/api/chat` usa streaming com modelo LLM.
> A primeira token chega em 2-5s, mas a resposta completa pode levar 20-60s.
> O SLO de latência mede o tempo até a última token (fim do stream).

---

## Calculando o Error Budget

```promql
-- Disponibilidade atual (30d)
(1 - (
  sum(rate(appback_http_requests_total{status=~"5.."}[30d]))
  /
  sum(rate(appback_http_requests_total[30d]))
)) * 100

-- Error budget restante (%)
-- Se disponibilidade = 99,6% e SLO = 99,5%:
-- budget consumido = (99,5% - 99,6%) / 0,5% = -20%  → sobraram 120% do budget
((disponibilidade - 0.995) / 0.005) * 100

-- Burn rate (quantas vezes mais rápido que o normal você está queimando)
-- burn rate = 1 → vai zerar o budget exatamente em 30 dias
-- burn rate = 6 → vai zerar em 5 dias
sum(rate(appback_http_requests_total{status=~"5.."}[1h]))
/
sum(rate(appback_http_requests_total[1h]))
/ 0.005    -- divide pelo error rate permitido (1 - SLO)
```

---

## Multi-window Multi-burn-rate Alerting (Google SRE Book)

Alertar apenas em burn rate alto evita falsos positivos.

| Alert | Burn rate | Janela | Urgência |
|-------|-----------|--------|----------|
| SLOErrorBudgetFastBurn | > 6x | 1h | Critical (acorda o on-call) |
| SLOErrorBudgetSlowBurn | > 1x | 6h | Warning (verifica no horário) |

As regras já estão no `prometheus-config.yaml`. Para ver os alertas ativos:

```bash
# No Prometheus UI: Status → Alerts
curl http://35.172.234.57:30909/api/v1/alerts | jq '.data.alerts[]'

# No AlertManager
curl http://35.172.234.57:30093/api/v2/alerts | jq '.[]'
```

---

## Exercícios

**[FÁCIL]** Acesse o Grafana → painel "Error Budget Restante". Quanto sobra do budget?

**[MÉDIO]** Escreva uma regra de alerta para o SLO de latência P95 > 30s por 10 minutos.
Adicione no bloco `rule_files` do `prometheus-config.yaml`.

**[DIFÍCIL]** Implemente um **SLO Burn Rate Dashboard** no Grafana que mostre:
- Burn rate atual (1h, 6h, 24h)
- Projeção: "se continuar assim, o budget zera em X horas"
```promql
-- Tempo restante (horas) = budget restante / taxa de consumo
(error_budget_remaining_fraction) / (burn_rate * error_rate_allowed / 3600)
```
