# Skill: drift-check

Detecta divergências entre o estado Terraform e os recursos reais na AWS.

## Uso

```
/drift-check
```

## Passos

1. `cd iac/terraform`
2. Execute `terraform plan` para cada módulo em `specs/infra.yaml`.
3. Filtre apenas planos que contêm mudanças (ignora "No changes").
4. Para cada divergência:
   - Identifique o recurso e o tipo de mudança (create / update / destroy).
   - Indique se é drift real (mudança fora do Terraform) ou atualização pendente.
5. Relatório consolidado:
   - Módulos sem drift: lista verde.
   - Módulos com drift: detalhes da divergência.
6. Sugira ação: aplicar o plano ou investigar a mudança manual.
