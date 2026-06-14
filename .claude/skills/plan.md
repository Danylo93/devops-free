# Skill: plan

Executa `terraform plan` para um módulo específico e retorna um resumo legível das mudanças.

## Uso

```
/plan [módulo]
```

Exemplos:
- `/plan network`
- `/plan compute`
- `/plan` (usa módulo=compute por padrão)

## Passos

1. Valide que as variáveis de ambiente AWS estão definidas.
2. `cd iac/terraform`
3. Execute `terraform plan -target=module.<módulo>` e capture a saída.
4. Resuma as mudanças: recursos a criar / modificar / destruir.
5. Destaque qualquer recurso marcado para **destroy** com aviso explícito.
6. Se houver erro, mostre a mensagem e sugira a causa provável.
