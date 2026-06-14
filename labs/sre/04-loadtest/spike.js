// k6 spike test — simula pico repentino de tráfego.
// Testa se o sistema aguentou um spike inesperado e se recuperou.
// Uso: k6 run --env BASE_URL=http://35.172.234.57 spike.js
import http from "k6/http";
import { check, sleep } from "k6";
import { Rate } from "k6/metrics";

const errorRate = new Rate("error_rate");
const BASE_URL  = __ENV.BASE_URL || "http://localhost:8080";

export const options = {
  stages: [
    { duration: "10s", target: 1  },  // baseline
    { duration: "5s",  target: 50 },  // spike repentino
    { duration: "30s", target: 50 },  // mantém o pico
    { duration: "5s",  target: 1  },  // queda repentina
    { duration: "30s", target: 1  },  // recuperação
  ],
  thresholds: {
    // Durante o spike, toleramos mais erros — o importante é a recuperação
    error_rate: ["rate<0.20"],
  },
};

export default function () {
  const res = http.get(`${BASE_URL}/api/health`);
  const ok  = check(res, {
    "respondeu":   (r) => r.status !== 0,
    "status < 500": (r) => r.status < 500,
  });
  errorRate.add(!ok);
  sleep(0.2);
}

export function handleSummary(data) {
  const maxRps    = data.metrics.http_reqs?.values?.rate?.toFixed(1) ?? "?";
  const p95       = data.metrics.http_req_duration?.values?.["p(95)"]?.toFixed(0) ?? "?";
  const errPct    = ((data.metrics.error_rate?.values?.rate ?? 0) * 100).toFixed(2);

  return {
    stdout: `
=== Spike Test Summary ===
Peak RPS:        ${maxRps} req/s
P95 duration:    ${p95}ms
Error rate:      ${errPct}%
Passou?          ${errPct < 20 ? "✓ SIM" : "✗ NÃO — revisar recursos do pod"}
`,
  };
}
