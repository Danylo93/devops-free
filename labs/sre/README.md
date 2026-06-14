# Lab SRE — devops-free

> **Foco:** manter sistemas confiáveis em produção — medir, alertar e responder a incidentes.
> Enquanto DevOps pergunta "como entregar mais rápido?", SRE pergunta "como não quebrar?"

## Por que SRE?

SRE (Site Reliability Engineering) é a disciplina criada pelo Google para aplicar
engenharia de software à operação de sistemas. Os princípios centrais:

| Conceito | Definição simples | Aqui no lab |
|----------|------------------|-------------|
| SLI | Métrica que mede confiabilidade | `error_rate`, `p95_latency` |
| SLO | Meta de confiabilidade (ex: 99,5%) | Disponibilidade do `/api/chat` |
| Error Budget | Quanto você pode "gastar" em falhas | 0,5% de requisições com erro/mês |
| Toil | Trabalho operacional repetitivo e manual | Alerts que não avisam ninguém |

---

## Pré-requisito: instalar o stack de monitoring

```bash
# Deploy Prometheus + Grafana + AlertManager no cluster
kubectl apply -f gitops/monitoring/

# Aguardar os pods ficarem prontos
kubectl rollout status deploy/prometheus  -n monitoring
kubectl rollout status deploy/grafana     -n monitoring
kubectl rollout status deploy/alertmanager -n monitoring

# URLs de acesso (substitua o IP do EC2)
echo "Prometheus:   http://35.172.234.57:30909"
echo "Grafana:      http://35.172.234.57:30300  (admin / devops-free)"
echo "AlertManager: http://35.172.234.57:30093"
```

> **Aviso Free Tier (t3.micro):** o stack de monitoring adiciona ~350 MB de RAM.
> Se pods ficarem em OOMKilled, pare o ArgoCD temporariamente:
> `kubectl scale deploy argocd-server -n argocd --replicas=0`
> Restaure depois: `kubectl scale deploy argocd-server -n argocd --replicas=1`

---

## Módulos

| # | Módulo | O que você aprende |
|---|--------|--------------------|
| [01](./01-observability/README.md) | Observabilidade | Prometheus, Grafana, métricas RED |
| [02](./02-slo/README.md) | SLO / Error Budget | Definir e monitorar SLOs |
| [03](./03-chaos/README.md) | Chaos Engineering | Quebrar coisas de forma controlada |
| [04](./04-loadtest/README.md) | Load Testing | Encontrar limites com k6 |
| [05](./05-incidents/README.md) | Gestão de Incidentes | Runbooks, on-call, postmortem |

---

## Filosofia do Lab

Cada módulo segue o ciclo SRE:

```
Medir (SLI) → Definir meta (SLO) → Alertar quando quebra → Responder (runbook) → Melhorar
```

Você vai:
1. Ver o sistema funcionando normal (baseline)
2. Introduzir falhas (chaos / load)
3. Detectar pela observabilidade
4. Responder usando runbooks
5. Escrever postmortem

---

## Checklist de Progressão

- [ ] Prometheus scraping o `app-back` com sucesso (`up{job="app-back"} == 1`)
- [ ] Grafana mostrando o SLO dashboard com dados reais
- [ ] Sei escrever uma query PromQL para calcular error rate
- [ ] Defini SLOs para availability e latência
- [ ] Executei um experimento de chaos e observei no Grafana
- [ ] Rodei um stress test com k6 e identifiquei o gargalo
- [ ] Escrevi um postmortem para um incidente simulado
