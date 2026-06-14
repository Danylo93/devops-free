# Módulo 05 — Ansible (Configuration Management)

## Ansible vs Terraform — qual a diferença?

| Característica | Terraform | Ansible |
|---------------|-----------|---------|
| O que faz | **Provisiona** infraestrutura (cria EC2, RDS, VPC) | **Configura** servidores (instala pacotes, ajusta configs) |
| Paradigma | Declarativo (descreve o estado final) | Procedural + declarativo (descreve tarefas) |
| State | Guarda state file | Sem state — re-execução = idempotente |
| Transporte | AWS API | SSH |
| Melhor para | Cloud resources | OS config, app deploy, orquestração |

**Regra prática:** Terraform cria a infra, Ansible configura o que está dentro.

```
Terraform cria o EC2
    ↓
Ansible configura o EC2 (instala k6, configura sysctl, etc.)
    ↓
kubectl/ArgoCD deploy as apps
```

---

## Conceitos fundamentais

```yaml
# Playbook: arquivo YAML com uma lista de Plays
- name: Nome descritivo do play        # ← Play
  hosts: control_plane                  # onde rodar
  become: true                          # sudo
  vars:
    minha_var: "valor"
  roles:
    - k3s-node                          # ← Role (conjunto de tasks)
  tasks:
    - name: Instalar nginx              # ← Task
      ansible.builtin.dnf:             # ← Módulo
        name: nginx
        state: present
```

**Inventário:** define os hosts e grupos
**Role:** reusável — tasks + defaults + handlers + templates
**Handler:** task que só roda quando notificada (ex: restart nginx)
**Fact:** variável coletada automaticamente (`ansible_os_family`, `ansible_memtotal_mb`)

---

## Setup

```bash
# Instalar Ansible (macOS)
brew install ansible

# Instalar Ansible (Linux)
pip3 install ansible

# Instalar coleções necessárias
cd ansible
ansible-galaxy collection install -r requirements.yml

# Verificar conectividade
ansible control_plane -m ping
# Esperado: k3s-dev | SUCCESS => {"ping": "pong"}

# Ver os fatos do host (tudo que o Ansible sabe sobre o servidor)
ansible control_plane -m setup | grep -E "ansible_(os|mem|processor|distribution)"
```

---

## Playbooks disponíveis

```bash
cd ansible   # sempre execute a partir daqui

# 1. Bootstrap completo (kubeconfig + secret + apps)
ANTHROPIC_API_KEY=sk-ant-... ansible-playbook playbooks/bootstrap.yml

# 2. Configurar o node (instala htop, jq, k6, sysctl)
ansible-playbook playbooks/configure-node.yml

# 3. Deploy do stack de monitoring
ansible-playbook playbooks/monitoring.yml

# 4. Rollback de um deployment
ansible-playbook playbooks/rollback.yml -e "deployment=back"

# Dry-run (--check = simula sem aplicar)
ansible-playbook playbooks/configure-node.yml --check

# Verbose (ver o que cada task faz)
ansible-playbook playbooks/bootstrap.yml -v
ansible-playbook playbooks/bootstrap.yml -vvv  # debug completo
```

---

## Hands-on

### 1. Testar conectividade e fatos

```bash
# Ping
ansible control_plane -m ping

# Ver memória disponível
ansible control_plane -m setup -a "filter=ansible_memtotal_mb"

# Rodar comando ad-hoc
ansible control_plane -m command -a "kubectl get nodes"
ansible control_plane -m command -a "df -h /"

# Instalar um pacote ad-hoc (sem playbook)
ansible control_plane -m dnf -a "name=tree state=present" --become
```

### 2. Explorar a role k3s-node

```bash
# Ver o que a role vai fazer (dry-run)
ansible-playbook playbooks/configure-node.yml --check --diff

# A flag --diff mostra o before/after de arquivos modificados
```

### 3. Criar um playbook de verificação de saúde

```bash
cat > /tmp/healthcheck.yml << 'EOF'
---
- name: Verificar saúde do cluster
  hosts: control_plane
  gather_facts: false
  tasks:
    - name: Nodes prontos
      command: kubectl get nodes --no-headers
      register: nodes
      changed_when: false

    - name: Pods não prontos
      command: kubectl get pods -A --field-selector=status.phase!=Running --no-headers
      register: bad_pods
      changed_when: false

    - name: Exibir resultado
      debug:
        msg:
          - "=== Nodes ==="
          - "{{ nodes.stdout_lines }}"
          - "=== Pods não-running ==="
          - "{{ bad_pods.stdout_lines if bad_pods.stdout_lines else ['Nenhum — tudo OK!'] }}"
EOF
ansible-playbook /tmp/healthcheck.yml
```

---

## Desafios

**[FÁCIL]** Execute `ansible control_plane -m setup` e encontre:
- O kernel version (`ansible_kernel`)
- Espaço livre em disco (`ansible_mounts`)
- Quantidade de CPUs (`ansible_processor_vcpus`)

**[MÉDIO]** Crie um playbook `playbooks/rotate-ecr-secret.yml` que:
1. Executa `/usr/local/bin/refresh-ecr-secret.sh` no node
2. Aguarda o pod reiniciar
3. Verifica que os pods estão rodando

**[DIFÍCIL]** Converta o playbook `bootstrap.yml` para usar o módulo `kubernetes.core.k8s`
em vez de `command: kubectl apply`. Instale a coleção `kubernetes.core` e
configure a variável `k8s_kubeconfig`.
```yaml
- name: Aplicar manifests
  kubernetes.core.k8s:
    kubeconfig: "{{ k3s.kubeconfig_local }}"
    src:        "{{ item }}"
    state:      present
  with_fileglob:
    - "{{ manifests.apps }}/*.yaml"
```

**[DIFÍCIL+]** Crie uma role `monitoring-check` que:
1. Verifica se os pods de monitoring estão rodando
2. Testa se o Prometheus retorna `up{job="app-back"} == 1`
3. Notifica via handler se algo estiver errado

---

## Checklist de Progressão

- [ ] `ansible control_plane -m ping` retornou SUCCESS
- [ ] Executei `configure-node.yml` com sucesso
- [ ] Entendo a diferença entre task, role e playbook
- [ ] Usei `--check --diff` para fazer dry-run
- [ ] Escrevi um playbook do zero
- [ ] Explorei os fatos (facts) do host com `-m setup`
