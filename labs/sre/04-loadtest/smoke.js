// k6 smoke test — sanidade básica: o sistema responde?
// Uso: k6 run --env BASE_URL=http://35.172.234.57 smoke.js
import http from "k6/http";
import { check, sleep } from "k6";
import { Rate } from "k6/metrics";

const errorRate = new Rate("error_rate");
const BASE_URL  = __ENV.BASE_URL || "http://localhost:8080";

export const options = {
  vus:      1,
  duration: "30s",
  thresholds: {
    http_req_duration: ["p(95)<5000"],   // health check deve ser rápido
    error_rate:        ["rate<0.01"],    // < 1% de erro
  },
};

export default function () {
  // 1. Health check
  const health = http.get(`${BASE_URL}/api/health`);
  const healthOk = check(health, {
    "health: status 200":      (r) => r.status === 200,
    "health: status ok":       (r) => JSON.parse(r.body).status === "ok",
    "health: response < 2s":   (r) => r.timings.duration < 2000,
  });
  errorRate.add(!healthOk);

  sleep(1);
}
