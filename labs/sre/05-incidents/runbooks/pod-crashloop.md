# Runbook: Pod em CrashLoopBackOff

**Severidade:** P2
**Serviços afetados:** qualquer pod no namespace `default`
**Tempo médio de resolução:** 10–20 minutos

---

## Detecção

Você chegou aqui porque:
- Alerta `BackendDown` disparou no AlertManager, OU
- `kubectl get pods` mostra `CrashLoopBackOff` ou `Error`, OU
- O Grafana mostra queda no request rate + spike de erros

---

## Diagnóstico (< 5 minutos)

```bash
# 1. Qual pod está problemático?
kubectl get pods -n default

# 2. Quantas vezes reiniciou?
kubectl get pods -o wide

# 3. Ver o erro (logs do container que crashou)
kubectl logs <POD_NAME> --previous

# 4. Ver eventos do pod (OOMKilled? ImagePullBackOff? Liveness probe?)
kubectl describe pod <POD_NAME> | tail -30

# 5. Se OOMKilled: confirme
kubectl describe pod <POD_NAME> | grep -A5 "Last State"
```

### Interpretando o motivo

| `kubectl describe` mostra | Causa provável | Ir para |
|---------------------------|---------------|---------|
| `OOMKilled` | Limite de RAM muito baixo | Passo A |
| `Back-off pulling image` | Imagem não existe ou credencial ECR expirou | Passo B |
| `Liveness probe failed` | App não responde no /api/health | Passo C |
| Exit code 1 + erro nos logs | Bug no código ou variável faltando | Passo D |

---

## Mitigação

### Passo A — OOMKilled

```bash
# Aumenta temporariamente o limite (sem commitar)
kubectl set resources deploy/back \
  --limits=memory=512Mi \
  --requests=memory=128Mi

# Causa raiz: ajustar em gitops/manifests/back-deployment.yaml
```

### Passo B — ImagePullBackOff

```bash
# Opção 1: regenerar o secret ECR (expira a cada 12h — cron já deveria renovar)
ssh -i ~/.ssh/k3s-key.pem ec2-user@35.172.234.57 \
  "sudo /usr/local/bin/refresh-ecr-secret.sh"

# Opção 2: verificar se a imagem existe no ECR
aws ecr describe-images --repository-name app-back --region us-east-1 \
  --query 'imageDetails[*].imageTags' --output table
```

### Passo C — Liveness probe

```bash
# Entre no container para checar
kubectl exec -it <POD_NAME> -- sh

# Dentro: teste manual
wget -qO- http://localhost:8080/api/health

# Se não responde: veja os logs ao vivo
kubectl logs -f <POD_NAME>
```

### Passo D — Bug / variável faltando

```bash
# Verificar se variáveis de ambiente estão presentes
kubectl exec deploy/back -- env | grep -E "ANTHROPIC|PORT|MODEL"

# Se ANTHROPIC_API_KEY estiver faltando:
kubectl create secret generic anthropic \
  --from-literal=api-key="$ANTHROPIC_API_KEY" \
  --dry-run=client -o yaml | kubectl apply -f -

# Forçar rolling restart para pegar o novo secret
kubectl rollout restart deploy/back
```

---

## Verificação de resolução

```bash
# Pod rodando e pronto
kubectl get pods -l app=back

# Health check OK
curl http://35.172.234.57/api/health

# No Grafana: error rate voltou a 0%
```

---

## Pós-incidente

1. Registre no Diário de Experimentos
2. Se P1 ou acima: escreva um postmortem (ver postmortem-template.md)
3. Abra uma issue com a melhoria para prevenir reincidência
