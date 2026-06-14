// k6 stress test — eleva a carga gradualmente para encontrar o limite.
// Uso: k6 run --env BASE_URL=http://35.172.234.57 stress.js
import http from "k6/http";
import { check, sleep } from "k6";
import { Rate, Trend } from "k6/metrics";

const errorRate    = new Rate("error_rate");
const healthTrend  = new Trend("health_duration");
const BASE_URL     = __ENV.BASE_URL || "http://localhost:8080";

export const options = {
  stages: [
    { duration: "30s", target: 1  },  // warm-up
    { duration: "60s", target: 5  },  // carga leve
    { duration: "60s", target: 10 },  // carga moderada
    { duration: "60s", target: 20 },  // carga alta
    { duration: "60s", target: 30 },  // stress — procure degradação
    { duration: "30s", target: 0  },  // cool-down
  ],
  thresholds: {
    http_req_duration: ["p(95)<10000"],  // SLO relaxado para health check sob carga
    error_rate:        ["rate<0.05"],    // até 5% de erro é aceitável no stress
  },
};

export default function () {
  // Só testa o health check no stress (chat é caro — usa API real)
  const res = http.get(`${BASE_URL}/api/health`, {
    tags: { endpoint: "health" },
  });

  const ok = check(res, {
    "status 200":     (r) => r.status === 200,
    "body válido":    (r) => r.body.includes('"status"'),
    "latência < 10s": (r) => r.timings.duration < 10000,
  });

  errorRate.add(!ok);
  healthTrend.add(res.timings.duration);

  sleep(0.5);
}
