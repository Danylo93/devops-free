# devops-free — Lab DevOps na AWS Free Tier

Pipeline completo CI/CD + GitOps rodando inteiramente no Free Tier da AWS:
k3s single-node (EC2 t3.micro), RDS MySQL 8.0, ALB, ECR e ArgoCD — com uma
aplicação de chat usando a API Claude (Anthropic) como workload de exemplo.

## Arquitetura

```
push em apps/**
    │
    ▼
[CI] SonarCloud → Build Docker → Push ECR
    │
    ▼
[CI] atualiza gitops/manifests/ com novo image tag → git commit
    │
    ▼
[ArgoCD] detecta commit → sync automático no k3s
    │
    ▼
ALB → Traefik (k3s) → front (/) e back (/api)
```

| Camada    | Stack                              | Diretório  |
|-----------|------------------------------------|------------|
| Apps      | Node 20 — front Vite, back Express + `@anthropic-ai/sdk` | `apps/` |
| GitOps    | ArgoCD + manifests k8s             | `gitops/`  |
| IaC       | Terraform orquestrado por Atmos    | `iac/`     |
| Specs     | OpenSpec da infra (fonte de verdade) | `specs/infra.yaml` |

## Aplicação de exemplo

- **`apps/back`** — Express na porta 8080. `POST /api/chat` conversa com o
  Claude (`claude-opus-4-8`, adaptive thinking) e devolve a resposta em
  streaming SSE. `GET /api/health` para probes. Exige `ANTHROPIC_API_KEY`
  (via Secret `anthropic` no cluster).
- **`apps/front`** — chat estático (Vite vanilla) servido por nginx,
  consome `/api` no mesmo host via Ingress.

Desenvolvimento local:

```bash
cd apps/back  && ANTHROPIC_API_KEY=sk-... PORT=18080 npm start
cd apps/front && npm run dev   # proxy /api → localhost:18080
```

## Infraestrutura (Atmos + Terraform)

Componentes em `iac/components/terraform/`, stack único `dev`
(`iac/stacks/dev.yaml`). Ordem de deploy: network → ecr → compute → mysql → loadbalancer.

```bash
cd iac

# Secrets via env (nunca commitar)
export TF_VAR_k3s_token=$(openssl rand -hex 16)
export TF_VAR_db_password="SuaSenha123!"

# Plan / apply por componente
atmos terraform plan   network -s dev
atmos terraform deploy network -s dev   # deploy = apply -auto-approve
atmos terraform deploy ecr -s dev
atmos terraform deploy compute -s dev
atmos terraform deploy mysql -s dev
atmos terraform deploy loadbalancer -s dev
```

O `compute` provisiona o k3s via user_data e já instala o ArgoCD
(NodePort 30808) e o refresh automático do `ecr-pull-secret` (cron 6h).

> Pré-requisito: EC2 Key Pair `k3s-key` criado no Console (us-east-1) e
> `~/.ssh/k3s-key.pem` local.

## Pós-provisioning

```bash
cd iac/components/terraform/compute && IP=$(terraform output -raw control_plane_public_ip)

# kubeconfig
ssh ec2-user@$IP 'sudo cat /etc/rancher/k3s/k3s.yaml' | sed "s/127.0.0.1/$IP/g" > ~/.kube/config

# Secret da API Claude (necessário para o /api/chat funcionar)
kubectl create secret generic anthropic --from-literal=api-key=sk-ant-...

# Deploy das apps (ou registre o app ArgoCD: kubectl apply -f gitops/apps/devops-free.yaml)
kubectl apply -f gitops/manifests/

# Senha inicial do ArgoCD (UI em http://$IP:30808)
ssh ec2-user@$IP "sudo kubectl -n argocd get secret argocd-initial-admin-secret -o jsonpath='{.data.password}' | base64 -d"
```

## GitHub Secrets (CI)

```
AWS_ACCESS_KEY_ID
AWS_SECRET_ACCESS_KEY
SONAR_TOKEN
```

## Limites Free Tier

`worker_count = 0` por padrão — 1× t3.micro (750 h/mês), RDS db.t3.micro
Single-AZ 20 GB, ALB 15 LCU/mês, ECR com lifecycle de 5 imagens.
Detalhes em `specs/infra.yaml`.
