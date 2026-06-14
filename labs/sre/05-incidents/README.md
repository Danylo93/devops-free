# Módulo 05 — Gestão de Incidentes

## O ciclo de um incidente

```
Detecção (alerta) → Triagem → Mitigação → Resolução → Postmortem
```

**Regra de ouro:** mitigue primeiro, investigue depois.
Um usuário não se importa com o porquê — ele quer o sistema funcionando.

---

## Runbooks disponíveis

| Incidente | Arquivo | Severidade |
|-----------|---------|-----------|
| Pod em CrashLoopBackOff | [pod-crashloop.md](runbooks/pod-crashloop.md) | P2 |
| Taxa de erro 5xx > 5% | [high-error-rate.md](runbooks/high-error-rate.md) | P1 |
| DB connection refused | [db-connection.md](runbooks/db-connection.md) | P1 |

---

## Simulando um incidente

### Incidente 1: CrashLoop (baixa severidade)

```bash
# Quebre o deployment com uma imagem inválida
kubectl set image deploy/back back=invalid-image:latest

# Observe o CrashLoop
kubectl get pods -w

# Siga o runbook: runbooks/pod-crashloop.md

# Resolva: restaure a imagem original
kubectl set image deploy/back back=983881957978.dkr.ecr.us-east-1.amazonaws.com/app-back:latest
```

### Incidente 2: Variável de ambiente faltando

```bash
# Remova a env var da API key
kubectl set env deploy/back ANTHROPIC_API_KEY-

# Observe: health check retorna api_key_configured=false
# O /api/chat retorna 503

# Resolva usando o runbook high-error-rate.md
```

---

## Severidades (definição do projeto)

| Nível | Critério | Response Time | Escalation |
|-------|----------|---------------|-----------|
| P0 | Sistema completamente fora | 15min | Acorda todo mundo |
| P1 | Funcionalidade principal degradada (SLO violado) | 1h | On-call |
| P2 | Funcionalidade secundária afetada | 4h | Ticket |
| P3 | Bug não urgente | Próximo sprint | Backlog |

---

## Template de Postmortem

Ver [postmortem-template.md](postmortem-template.md).

## Exercícios

**[FÁCIL]** Simule o Incidente 1 (CrashLoop) e siga o runbook até a resolução.
Registre quanto tempo levou cada etapa.

**[MÉDIO]** Crie um runbook para o incidente "Grafana inacessível"
(o pod do Grafana fica em CrashLoop ou OOMKilled no t3.micro).

**[DIFÍCIL]** Configure o AlertManager para enviar alertas para um webhook real.
Use `https://webhook.site` (serviço gratuito) para capturar e inspecionar o payload.
