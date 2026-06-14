# Postmortem: [TÍTULO DO INCIDENTE]

> **Regra do postmortem:** sem culpa. O objetivo é melhorar o sistema, não punir pessoas.
> Baseado no formato do Google SRE Book.

---

## Resumo

| Campo | Valor |
|-------|-------|
| Data do incidente | YYYY-MM-DD |
| Duração | HH:MM |
| Severidade | P0 / P1 / P2 |
| Serviços afetados | app-back, front, etc. |
| Impacto | ~X usuários, Y% das requisições falharam por Z minutos |
| Responsável pelo postmortem | @nome |
| Status | Rascunho / Em revisão / Fechado |

---

## Timeline

_Use UTC. Seja preciso — cada minuto conta para calcular MTTR._

| Hora (UTC) | Evento |
|-----------|--------|
| HH:MM | Alerta `SLOErrorBudgetFastBurn` disparou |
| HH:MM | On-call reconheceu o alerta |
| HH:MM | Incidente declarado P1 |
| HH:MM | Causa raiz identificada |
| HH:MM | Mitigação aplicada |
| HH:MM | Error rate voltou a 0% |
| HH:MM | Incidente encerrado |

**MTTA** (Mean Time To Acknowledge): X min
**MTTM** (Mean Time To Mitigate): X min
**MTTR** (Mean Time To Resolve): X min

---

## Causa Raiz

_O que tecnicamente causou o incidente? Seja específico._

> Exemplo: "O secret `anthropic` foi deletado durante a rotação manual de credenciais.
> O pod reiniciou e passou a responder 503 para todas as requisições de chat."

---

## Impacto

- **Disponibilidade:** X% das requisições falharam
- **Error budget consumido:** ~Y% do budget mensal
- **Usuários afetados:** estimativa

---

## O que foi bem

_Coisas que funcionaram como esperado durante o incidente._

- O alerta disparou corretamente em menos de 2 minutos
- O runbook tinha os passos corretos
- A mitigação (rollback) foi executada sem erros

---

## O que poderia ser melhor

_Sem culpa — foque em sistemas e processos._

- O runbook não cobria o passo X → **Ação:** atualizar o runbook
- Não havia alerta para Y → **Ação:** adicionar regra no prometheus-config.yaml
- A rotação de credenciais foi manual → **Ação:** automatizar com cron/ExternalSecrets

---

## Ações de Melhoria

| Ação | Responsável | Prazo | Issue |
|------|-------------|-------|-------|
| Automatizar rotação do secret `anthropic` | @nome | 1 sprint | #XX |
| Adicionar alerta para Z | @nome | esta semana | #XX |
| Documentar procedimento de rotação | @nome | 2 dias | #XX |

---

## Lições aprendidas

_O que este incidente ensinou que vale registrar para a equipe?_

1. ...
2. ...
