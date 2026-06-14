import express from "express";
import Anthropic from "@anthropic-ai/sdk";
import { register, Counter, Histogram, collectDefaultMetrics } from "prom-client";

const PORT  = process.env.PORT  || 8080;
const MODEL = process.env.ANTHROPIC_MODEL || "claude-sonnet-4-6";
const MAX_HISTORY = 40;

// ── Prometheus metrics ────────────────────────────────────────────────────────
collectDefaultMetrics({ prefix: "appback_" });

const httpReqTotal = new Counter({
  name: "appback_http_requests_total",
  help: "Total de requisições HTTP",
  labelNames: ["method", "path", "status"],
});

const httpReqDuration = new Histogram({
  name: "appback_http_request_duration_seconds",
  help: "Duração das requisições HTTP em segundos",
  labelNames: ["method", "path"],
  buckets: [0.005, 0.01, 0.025, 0.05, 0.1, 0.25, 0.5, 1, 2.5, 5, 10],
});

// ── System prompt ────────────────────────────────────────────────────────────
const SYSTEM_PROMPT = `\
Você é o assistente de DevOps do projeto devops-free — uma plataforma AWS Free Tier com k3s, ArgoCD, ECR, ALB e RDS MySQL.

Contexto da infraestrutura:
- Cluster: k3s single-node (t3.micro EC2) em us-east-1
- GitOps: ArgoCD sincroniza gitops/manifests/ automaticamente a cada commit
- CI/CD: GitHub Actions → SonarCloud → ECR push → atualiza manifests → ArgoCD sync
- IaC: Terraform orquestrado pelo Atmos (ordem: network → ecr → compute → mysql → loadbalancer)
- Registry: AWS ECR (983881957978.dkr.ecr.us-east-1.amazonaws.com)
- Banco: RDS MySQL 8.0, db.t3.micro, endpoint k3s-mysql.c29mkas48exm.us-east-1.rds.amazonaws.com
- Ingress: Traefik (k3s built-in) → front (/) e back (/api)
- ALB: k3s-alb-2084290866.us-east-1.elb.amazonaws.com
- EC2: 35.172.234.57 (ArgoCD UI na porta 30808)
- Observabilidade: Prometheus em monitoring/prometheus:9090, Grafana em monitoring/grafana:3000

Quando relevante, forneça comandos prontos para uso (kubectl, atmos, aws cli, bash).
Use markdown para formatar respostas com blocos de código, tabelas e listas.
Seja objetivo e direto — prefira exemplos concretos a explicações longas.
Responda no idioma em que o usuário escrever.`;

// ── Express app ──────────────────────────────────────────────────────────────
const app = express();

app.use((req, res, next) => {
  res.setHeader("Access-Control-Allow-Origin", "*");
  res.setHeader("Access-Control-Allow-Headers", "Content-Type");
  res.setHeader("Access-Control-Allow-Methods", "GET,POST,OPTIONS");
  if (req.method === "OPTIONS") return res.sendStatus(204);
  next();
});

// Metrics middleware (skip /metrics itself to avoid recursion)
app.use((req, res, next) => {
  if (req.path === "/metrics") return next();
  const end = httpReqDuration.startTimer({ method: req.method, path: req.path });
  res.on("finish", () => {
    httpReqTotal.inc({ method: req.method, path: req.path, status: res.statusCode });
    end();
  });
  next();
});

app.use(express.json({ limit: "2mb" }));

// Lazy Anthropic client — pod starts and answers probes even before Secret exists
let client = null;
function getClient() {
  if (!process.env.ANTHROPIC_API_KEY) return null;
  if (!client) client = new Anthropic();
  return client;
}

// ── Routes ───────────────────────────────────────────────────────────────────

app.get("/metrics", async (_req, res) => {
  res.set("Content-Type", register.contentType);
  res.end(await register.metrics());
});

app.get("/api/health", (_req, res) => {
  res.json({
    status: "ok",
    model: MODEL,
    api_key_configured: Boolean(process.env.ANTHROPIC_API_KEY),
  });
});

app.post("/api/chat", async (req, res) => {
  const { messages } = req.body ?? {};

  if (!Array.isArray(messages) || messages.length === 0) {
    return res.status(400).json({ error: "Body deve conter 'messages' (array não vazio)." });
  }
  const valid = messages.every(
    (m) => m && (m.role === "user" || m.role === "assistant") && typeof m.content === "string"
  );
  if (!valid || messages[0].role !== "user") {
    return res.status(400).json({
      error: "Cada mensagem precisa de role user/assistant e content string; a primeira deve ser user.",
    });
  }

  const anthropic = getClient();
  if (!anthropic) {
    return res.status(503).json({ error: "ANTHROPIC_API_KEY não configurada no servidor." });
  }

  const trimmed = messages.length > MAX_HISTORY ? messages.slice(-MAX_HISTORY) : messages;

  res.setHeader("Content-Type", "text/event-stream");
  res.setHeader("Cache-Control", "no-cache");
  res.setHeader("Connection", "keep-alive");
  res.flushHeaders();

  const send = (payload) => res.write(`data: ${JSON.stringify(payload)}\n\n`);

  try {
    const stream = anthropic.messages.stream({
      model: MODEL,
      max_tokens: 16000,
      thinking: { type: "adaptive" },
      system: SYSTEM_PROMPT,
      messages: trimmed,
    });

    req.on("close", () => stream.abort());
    stream.on("text", (delta) => send({ text: delta }));

    const final = await stream.finalMessage();
    send({ done: true, usage: final.usage, stop_reason: final.stop_reason });
    res.write("data: [DONE]\n\n");
  } catch (error) {
    if (error instanceof Anthropic.APIError) {
      send({ error: `Claude API error ${error.status}: ${error.message}` });
    } else if (error?.name !== "APIUserAbortError") {
      send({ error: "Erro interno ao chamar a API." });
      console.error("chat error:", error);
    }
  } finally {
    res.end();
  }
});

app.listen(PORT, () => {
  console.log(`app-back porta ${PORT} — modelo ${MODEL}`);
});
