# Runbook: DB Connection Refused / Timeout

**Severidade:** P1
**Componente:** RDS MySQL — `k3s-mysql.c29mkas48exm.us-east-1.rds.amazonaws.com:3306`

---

> **Nota:** o `app-back` atual não usa o banco (só a API Claude).
> Este runbook se aplica quando você adicionar uma funcionalidade que use o RDS
> (histórico de conversas, autenticação, etc.).

---

## Sintomas

- Requisições com erro `ECONNREFUSED`, `ETIMEDOUT` ou `ER_ACCESS_DENIED`
- Latência aumentando (retries de conexão)

---

## Diagnóstico

```bash
# 1. RDS está "available"?
aws rds describe-db-instances \
  --db-instance-identifier k3s-mysql \
  --query 'DBInstances[0].DBInstanceStatus' \
  --region us-east-1

# 2. Testar conectividade do pod (requer mysql-client no container)
kubectl exec -it deploy/back -- sh
# Dentro do container:
# nc -zv k3s-mysql.c29mkas48exm.us-east-1.rds.amazonaws.com 3306

# 3. Checar Security Group — porta 3306 liberada para o SG do EC2?
aws ec2 describe-security-groups \
  --filters "Name=group-name,Values=k3s-rds-sg" \
  --query 'SecurityGroups[0].IpPermissions' \
  --region us-east-1

# 4. Checar se o RDS está no Free Tier (não foi parado por inatividade)
aws rds describe-db-instances \
  --db-instance-identifier k3s-mysql \
  --query 'DBInstances[0].[DBInstanceStatus,Endpoint.Address]' \
  --region us-east-1
```

---

## Mitigações

### RDS parado (Free Tier inatividade)

```bash
aws rds start-db-instance \
  --db-instance-identifier k3s-mysql \
  --region us-east-1

# Aguardar ~5 minutos para ficar "available"
watch aws rds describe-db-instances \
  --db-instance-identifier k3s-mysql \
  --query 'DBInstances[0].DBInstanceStatus' \
  --region us-east-1
```

### Connection pool esgotada

```bash
# Reiniciar o pod para liberar conexões
kubectl rollout restart deploy/back

# Longo prazo: configurar pool limits no código da aplicação
```

### Security Group bloqueando

```bash
# Verificar e corrigir via Terraform
cd iac
atmos terraform plan network -s dev
# Se o SG foi alterado manualmente, reaplique:
atmos terraform deploy network -s dev
```
