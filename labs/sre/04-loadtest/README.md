# Módulo 04 — Load Testing com k6

## Instalação

```bash
# macOS
brew install k6

# Linux
sudo gpg --no-default-keyring --keyring /usr/share/keyrings/k6-archive-keyring.gpg \
  --keyserver hkp://keyserver.ubuntu.com:80 --recv-keys C5AD17C747E3415A3642D57D77C6C491D6AC1D69
echo "deb [signed-by=/usr/share/keyrings/k6-archive-keyring.gpg] https://dl.k6.io/deb stable main" \
  | sudo tee /etc/apt/sources.list.d/k6.list
sudo apt-get update && sudo apt-get install k6
```

## Scripts disponíveis

| Script | Objetivo | Usuários | Duração |
|--------|----------|----------|---------|
| `smoke.js` | Sanidade — sistema responde? | 1 | 30s |
| `stress.js` | Encontrar o limite | 1→20 | 5min |
| `spike.js` | Como reage a picos? | 1→50→1 | 3min |

## Como rodar

```bash
BASE_URL=http://35.172.234.57

# Smoke (sempre rode antes dos outros)
k6 run --env BASE_URL=$BASE_URL labs/sre/04-loadtest/smoke.js

# Stress (abra o Grafana antes)
k6 run --env BASE_URL=$BASE_URL labs/sre/04-loadtest/stress.js

# Spike
k6 run --env BASE_URL=$BASE_URL labs/sre/04-loadtest/spike.js

# Exportar resultados para CSV
k6 run --env BASE_URL=$BASE_URL --out csv=/tmp/results.csv labs/sre/04-loadtest/stress.js
```

## O que observar no Grafana durante o teste

1. **Request Rate** — sobe conforme k6 adiciona usuários virtuais (VUs)
2. **Error Rate** — deve permanecer 0% no smoke; pode subir no stress/spike
3. **P95 Latência** — acompanha a carga; procure o ponto de inflexão
4. **Error Budget** — cada erro no teste consome budget real

## Interpretando resultados

```
http_req_duration............: avg=245ms p(95)=890ms p(99)=1400ms
http_req_failed..............: 0.00%
checks.......................: 100.00%
```

- `p(95) < 30000ms` → latência SLO OK
- `http_req_failed = 0%` → availability SLO OK
- Se `p(95)` dobra com 2x usuários → sistema não escala linearmente (gargalo!)

## Exercícios

**[FÁCIL]** Execute o smoke test e confirme que todos os checks passam.

**[MÉDIO]** No stress test, encontre o número de VUs onde `http_req_failed` começa a subir.
Isso é o **breaking point** do sistema.

**[DIFÍCIL]** Crie um script `soak.js` que mantém 5 VUs por 30 minutos. 
Observe se há memory leak (RAM subindo continuamente) no Grafana (métrica `appback_process_resident_memory_bytes`).
