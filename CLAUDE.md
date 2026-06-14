# Harness do Agente — devops-free

## Arquitetura do repositório

```
devops-free/
├── apps/               ← CÓDIGO  — fonte das aplicações e Dockerfiles
│   ├── front/          push aqui dispara o CI (build + ECR + atualiza gitops/)
│   └── back/
│
├── gitops/             ← GITOPS  — manifests k8s gerenciados pelo ArgoCD
│   ├── apps/           ArgoCD Application CRDs
│   └── manifests/      Deployments/Services/Ingress (atualizados pelo CI)
│
├── iac/                ← IAC     — infraestrutura como código
│   ├── terraform/      provider AWS + módulos (network, compute, ecr, mysql, lb)
│   └── atmos/          orquestração de ambientes
│
├── specs/              OpenSpec da infra (fonte de verdade para o agente)
├── sonar-project.properties
├── CLAUDE.md           este arquivo
└── .github/workflows/ci-cd.yml
```

## Fluxo completo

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
```

## Stack

| Domínio  | Ferramenta          | Diretório         |
|----------|---------------------|-------------------|
| Código   | Node / qualquer     | `apps/`           |
| GitOps   | ArgoCD              | `gitops/`         |
| IaC      | Terraform + Atmos   | `iac/`            |
| Registry | AWS ECR             | —                 |
| Cluster  | k3s (t3.micro)      | —                 |
| DB       | RDS MySQL 8.0       | —                 |
| LB       | AWS ALB             | —                 |
| Análise  | SonarCloud          | `sonar-project.properties` |

## Comandos IaC (Atmos)

```bash
cd iac

# Variáveis sensíveis (nunca commitar)
export TF_VAR_k3s_token=$(openssl rand -hex 16)
export TF_VAR_db_password="SuaSenha123!"

# Plan / apply por componente (ordem: network → ecr → compute → mysql → loadbalancer)
atmos terraform plan   network -s dev
atmos terraform deploy network -s dev   # deploy = apply -auto-approve

# Estados locais por workspace: components/terraform/<comp>/terraform.tfstate.d/dev/
```

## ArgoCD

```bash
# Acessar UI
open http://35.172.234.57:30808

# Senha inicial
ssh ec2-user@35.172.234.57 \
  "sudo kubectl -n argocd get secret argocd-initial-admin-secret \
   -o jsonpath='{.data.password}' | base64 -d"

# Registrar app (após preencher gitops/apps/devops-free.yaml)
kubectl apply -f gitops/apps/devops-free.yaml
```

## kubeconfig

```bash
ssh ec2-user@35.172.234.57 'sudo cat /etc/rancher/k3s/k3s.yaml' \
  | sed 's/127.0.0.1/35.172.234.57/g' > ~/.kube/config
kubectl get nodes
```

## GitHub Secrets necessários

```
AWS_ACCESS_KEY_ID
AWS_SECRET_ACCESS_KEY
SONAR_TOKEN
```

## Regras

- Mudanças em `apps/**` → disparam CI/CD automaticamente.
- Mudanças em `iac/**` → aplicar manualmente via `terraform apply`.
- Mudanças em `gitops/**` → ArgoCD sincroniza automaticamente.
- Nunca commitar `terraform.tfvars`, `*.pem` ou credenciais.
- `worker_count = 0` por padrão — cada worker extra consome horas Free Tier.
