# Lab DevOps — devops-free

> **Foco:** automatizar entrega, infraestrutura como código e gitops.
> Você constrói, você entrega — sem depender de ninguém para colocar software em produção.

## Por que DevOps?

DevOps é a cultura + conjunto de práticas que elimina o atrito entre desenvolver e operar software.
Os três pilares deste lab:

| Pilar | Prática | Ferramenta |
|-------|---------|-----------|
| Infraestrutura como Código | Reproduzir infra com um comando | Terraform + Atmos |
| Entrega Contínua | Cada commit vai a produção automaticamente | GitHub Actions + ECR |
| GitOps | Cluster se sincroniza sozinho com o Git | ArgoCD |

---

## Módulo 01 — IaC com Terraform + Atmos

**O que aprender:** criar, modificar e destruir infraestrutura de forma declarativa e segura.

### Conceitos
- **State file:** onde o Terraform guarda o que foi criado. Nunca edite manualmente.
- **workspace:** isola ambientes (`dev`, `staging`, `prod`) com o mesmo código.
- **Atmos:** orquestrador de stacks — chama os componentes na ordem certa.

### Hands-on

```bash
cd iac

# 1. Veja o que seria criado (sem aplicar)
atmos terraform plan network -s dev

# 2. Veja os outputs do que já existe
atmos terraform output network -s dev
atmos terraform output compute -s dev

# 3. Inspecione o state
cd components/terraform/network
terraform workspace select dev
terraform state list
terraform state show aws_vpc.main
```

### Desafios

**[FÁCIL]** Adicione uma tag `Env = dev` em todos os recursos do módulo `network`.
```
Arquivo: iac/components/terraform/network/main.tf
Dica: use locals { common_tags = { Env = terraform.workspace } }
```

**[MÉDIO]** Crie um novo componente Terraform `iac/components/terraform/ecr-extra` que provisiona
um segundo repositório ECR chamado `app-worker`. Reutilize a estrutura do componente `ecr`.

**[DIFÍCIL]** Adicione um segundo ambiente `staging` no Atmos. Crie `iac/stacks/staging.yaml`
baseado no `dev.yaml` e aplique só o componente `network` nele.

---

## Módulo 02 — CI/CD com GitHub Actions

**O que aprender:** automatizar testes, build e deploy com pipelines.

### Pipeline atual

```
push em apps/** (exceto gitops/ e iac/)
         │
    [sonar] análise de qualidade
         │
    [build-push] (front e back em paralelo)
         │   Build Docker → Push ECR com SHA do commit como tag
         │   Cache de layers (GitHub Actions cache)
         │
    [update-manifests] atualiza a tag nos yamls do gitops/
         │
    [ArgoCD] detecta o commit e sincroniza no k3s
```

### Hands-on

```bash
# Veja o último run
gh run list --limit 5

# Veja os logs de um run
gh run view <RUN_ID> --log

# Force um re-run
gh run rerun <RUN_ID>
```

### Desafios

**[FÁCIL]** Adicione um step de `npm test` no job `build-push` antes do build Docker.
```
Dica: adicione um script "test": "node --test" no package.json do back
e crie apps/back/src/index.test.js com um assert básico.
```

**[MÉDIO]** Adicione scan de vulnerabilidades com Trivy antes do push para ECR.
```yaml
# Acrescente no job build-push, após o build e antes do push:
- name: Trivy scan
  uses: aquasecurity/trivy-action@master
  with:
    image-ref: ${{ steps.login-ecr.outputs.registry }}/app-${{ matrix.app }}:${{ steps.meta.outputs.tag }}
    format: table
    exit-code: 1        # falha o job se encontrar HIGH ou CRITICAL
    severity: HIGH,CRITICAL
```

**[DIFÍCIL]** Implemente Canary Deployment: ao fazer push para uma branch `canary/*`,
o CI deve criar uma tag `canary-<sha>` e atualizar um deployment separado
`gitops/manifests/back-canary.yaml` com 1 réplica e o label `track: canary`.

---

## Módulo 03 — Containers e Kubernetes

**O que aprender:** construir imagens eficientes e operar no cluster.

### Hands-on

```bash
# Inspecionar pods rodando
kubectl get pods -A
kubectl describe pod <POD> -n default

# Ver logs em tempo real
kubectl logs -f deploy/back

# Entrar no container
kubectl exec -it deploy/back -- sh

# Ver consumo de recursos
kubectl top pods
kubectl top nodes

# Ver o Ingress (rotas)
kubectl get ingress -A
```

### Desafios

**[FÁCIL]** O Dockerfile do `back` cria um usuário `app` mas não define `WORKDIR`
com as permissões corretas. Verifique e corrija.
```
Dica: ls -la /app dentro do container — quem é o dono dos arquivos?
```

**[MÉDIO]** Adicione um `HorizontalPodAutoscaler` para o deployment `back`:
scale entre 1 e 3 réplicas quando CPU > 60%.
```
Arquivo: gitops/manifests/back-hpa.yaml
Dica: requer que metrics-server esteja rodando (k3s inclui por padrão).
```

**[DIFÍCIL]** Implemente Blue/Green deployment para o `front`:
- `front-blue` e `front-green` como Deployments separados
- Um Service `front` que aponta para o label `track: blue` (ou `green`)
- Troca sem downtime: mudar o selector do Service

---

## Módulo 04 — GitOps com ArgoCD

**O que aprender:** deixar o cluster se autossincronizar com o repositório.

### Hands-on

```bash
# Acessar a UI
open http://35.172.234.57:30808
# Senha: kubectl -n argocd get secret argocd-initial-admin-secret -o jsonpath='{.data.password}' | base64 -d

# Via CLI
argocd login 35.172.234.57:30808 --insecure

# Status das apps
argocd app list
argocd app get devops-free

# Sync manual
argocd app sync devops-free

# Ver diferenças (o que está no git vs no cluster)
argocd app diff devops-free

# Rollback para a revisão anterior
argocd app rollback devops-free
```

### Desafios

**[FÁCIL]** Edite `gitops/manifests/back-deployment.yaml` manualmente (aumenta replicas para 2),
faça commit e push. Observe o ArgoCD detectar e sincronizar sozinho.

**[MÉDIO]** Configure o ArgoCD para sincronizar automaticamente o namespace `monitoring`
(crie `gitops/apps/monitoring.yaml` baseado no `devops-free.yaml`).

**[DIFÍCIL]** Configure uma `SyncPolicy` com `automated.prune: true` para que recursos
removidos do Git sejam deletados do cluster automaticamente. Teste removendo um manifest
e verificando que o recurso some do cluster.

---

## Checklist de Progressão

- [ ] Consigo rodar `atmos terraform plan` sem erros
- [ ] Entendo o que é um state file e por que não commitar
- [ ] Consigo adicionar um step no CI e ver ele executar
- [ ] Consigo fazer rollback de uma imagem via ArgoCD
- [ ] Sei inspecionar logs e métricas de um pod em produção
- [ ] Implementei pelo menos um desafio DIFÍCIL
