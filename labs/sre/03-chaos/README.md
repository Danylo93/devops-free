# Módulo 03 — Chaos Engineering

> "Se algo vai quebrar, é melhor que quebre quando você quer." — Princípio Netflix

## O que é Chaos Engineering?

Chaos Engineering é a disciplina de introduzir falhas controladas em produção
(ou em ambiente de lab) para encontrar fraquezas antes que os usuários encontrem.

**Não é** vandalismo. É um experimento científico:
1. **Hipótese:** "o sistema se recupera de X em Y segundos"
2. **Experimento:** injete X
3. **Observação:** meça o impacto no Grafana
4. **Conclusão:** confirme ou refute a hipótese

---

## Pré-requisito

```bash
# Configure o kubeconfig
export KUBECONFIG=~/.kube/config-devops-free

# Confirme acesso
kubectl get nodes
```

---

## Experimento 1: Pod Kill (Blast Radius: Baixo)

**Hipótese:** o k8s reinicia o pod `back` em < 30 segundos sem impacto duradouro no SLO.

```bash
# Passo 1: abra o Grafana (SLO dashboard) e monitor-e em tempo real
# Passo 2: execute o chaos
bash labs/sre/03-chaos/pod-kill.sh back

# Passo 3: observe
kubectl get pods -w              # veja o pod reiniciando
kubectl events --for deploy/back  # veja os eventos
```

**O que observar no Grafana:**
- Spike no error rate durante os ~10s que o pod fica down
- Automatic recovery (rate volta a 0)
- Impacto no error budget (pequeno, < 0.01%)

---

## Experimento 2: Latência Artificial (Blast Radius: Baixo)

**Hipótese:** latência artificial de 2s não viola o SLO de P95 < 30s.

```bash
# Requer tc (traffic control) no node — via SSH
bash labs/sre/03-chaos/network-latency.sh add 2000  # +2s de latência

# Observe no Grafana: P95 latência sobe ~2s
# Reverta
bash labs/sre/03-chaos/network-latency.sh remove
```

---

## Experimento 3: Sem API Key (Blast Radius: Médio)

**Hipótese:** sem a `ANTHROPIC_API_KEY`, o backend responde 503 e o SLO de availability é violado.

```bash
# Delete o secret (simula rotação falhada de credencial)
kubectl delete secret anthropic

# Observe: /api/chat retorna 503 → SLO alert dispara
curl http://35.172.234.57/api/health    # api_key_configured: false
curl -X POST http://35.172.234.57/api/chat \
  -H 'Content-Type: application/json' \
  -d '{"messages":[{"role":"user","content":"teste"}]}'

# Restaure
kubectl create secret generic anthropic \
  --from-literal=api-key="$ANTHROPIC_API_KEY"
```

---

## Diário de Experimentos

Registre cada experimento:

```markdown
## Experimento: <nome>
- Data: 2026-XX-XX
- Hipótese: ...
- Resultado: confirmada / refutada
- Impacto: <spike de X% no error rate por Y segundos>
- Ação: <melhoria implementada ou não necessária>
```
