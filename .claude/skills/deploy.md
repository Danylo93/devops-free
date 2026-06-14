# Skill: deploy

Aplica a infraestrutura AWS (IaC) em ordem segura com confirmação antes de cada apply.

## Uso

```
/deploy [env]
```

Exemplos:
- `/deploy dev`
- `/deploy prod`

## Passos

1. Verifique variáveis de ambiente AWS (`AWS_ACCESS_KEY_ID`, `TF_VAR_k3s_token`, `TF_VAR_db_password`).
2. Leia `specs/infra.yaml` para obter a ordem de deploy dos módulos.
3. `cd iac/terraform`
4. Para cada módulo na ordem definida:
   a. Execute `terraform plan -target=module.<módulo>` e mostre o resumo.
   b. Peça confirmação explícita antes de prosseguir.
   c. Execute `terraform apply -target=module.<módulo>` somente após confirmação.
5. Exiba os outputs ao final (`terraform output`).

## Restrições

- Nunca fazer apply em `prod` sem confirmação dupla.
- Nunca usar `-auto-approve` sem confirmação explícita do usuário.
- Se qualquer módulo falhar, interromper e reportar o erro.
