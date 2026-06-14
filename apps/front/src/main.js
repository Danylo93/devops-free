import { marked } from "marked";

// Configure marked: safe defaults for Claude's output
marked.use({
  breaks: true,
  gfm: true,
});

const chat     = document.getElementById("chat");
const composer = document.getElementById("composer");
const input    = document.getElementById("input");
const sendBtn  = document.getElementById("send");
const newChatBtn = document.getElementById("new-chat");
const statusBadge = document.getElementById("status");

// Histórico no formato da Messages API: [{role, content}]
let history = [];

// ── helpers ──────────────────────────────────────────────────────────────────

async function checkHealth() {
  try {
    const res  = await fetch("/api/health");
    const data = await res.json();
    if (data.status === "ok" && data.api_key_configured) {
      statusBadge.textContent = data.model;
      statusBadge.className   = "badge ok";
    } else {
      statusBadge.textContent = "sem API key";
      statusBadge.className   = "badge err";
    }
  } catch {
    statusBadge.textContent = "offline";
    statusBadge.className   = "badge err";
  }
}

function renderMarkdown(text) {
  const html = marked.parse(text);
  const div  = document.createElement("div");
  div.className = "markdown";
  div.innerHTML = html;
  return div;
}

function addCopyButton(bubble, getText) {
  const btn = document.createElement("button");
  btn.className   = "copy-btn";
  btn.title       = "Copiar";
  btn.textContent = "⎘";
  btn.addEventListener("click", async () => {
    await navigator.clipboard.writeText(getText());
    btn.textContent = "✓";
    setTimeout(() => (btn.textContent = "⎘"), 1500);
  });
  bubble.appendChild(btn);
}

function addMessage(role, text = "") {
  const bubble = document.createElement("div");
  bubble.className = `msg ${role}`;

  if (role === "assistant") {
    const content = renderMarkdown(text);
    bubble.appendChild(content);
    addCopyButton(bubble, () => bubble.querySelector(".markdown")?.textContent ?? "");
  } else {
    bubble.textContent = text;
  }

  chat.appendChild(bubble);
  chat.scrollTop = chat.scrollHeight;
  return bubble;
}

function updateAssistantBubble(bubble, text) {
  const prev = bubble.querySelector(".markdown");
  if (prev) prev.remove();
  const content = renderMarkdown(text);
  bubble.insertBefore(content, bubble.querySelector(".copy-btn") ?? null);
  chat.scrollTop = chat.scrollHeight;
}

function showWelcome() {
  const welcome = document.createElement("div");
  welcome.id        = "welcome";
  welcome.className = "welcome";
  welcome.innerHTML =
    `<p class="welcome-icon">⚡</p>
     <p>Assistente do <strong>devops-free</strong></p>
     <p class="muted">k3s · ArgoCD · ECR · ALB · RDS MySQL · Terraform</p>`;
  chat.appendChild(welcome);
}

// ── auto-resize textarea ─────────────────────────────────────────────────────

function resizeInput() {
  input.style.height = "auto";
  input.style.height = Math.min(input.scrollHeight, 160) + "px";
}
input.addEventListener("input", resizeInput);

// ── send ─────────────────────────────────────────────────────────────────────

async function sendMessage(text) {
  document.getElementById("welcome")?.remove();

  history.push({ role: "user", content: text });
  addMessage("user", text);

  const bubble = addMessage("assistant");
  bubble.classList.add("pending");
  let answer = "";

  try {
    const res = await fetch("/api/chat", {
      method:  "POST",
      headers: { "Content-Type": "application/json" },
      body:    JSON.stringify({ messages: history }),
    });

    if (!res.ok) {
      const data = await res.json().catch(() => ({}));
      throw new Error(data.error || `HTTP ${res.status}`);
    }

    const reader  = res.body.getReader();
    const decoder = new TextDecoder();
    let buffer    = "";

    while (true) {
      const { done, value } = await reader.read();
      if (done) break;
      buffer += decoder.decode(value, { stream: true });

      const lines = buffer.split("\n\n");
      buffer = lines.pop();

      for (const line of lines) {
        if (!line.startsWith("data: ")) continue;
        const payload = line.slice(6);
        if (payload === "[DONE]") continue;

        const event = JSON.parse(payload);
        if (event.text) {
          answer += event.text;
          updateAssistantBubble(bubble, answer);
        } else if (event.error) {
          throw new Error(event.error);
        }
      }
    }

    history.push({ role: "assistant", content: answer });
  } catch (err) {
    bubble.classList.add("error");
    updateAssistantBubble(bubble, answer ? `${answer}\n\n*${err.message}*` : err.message);
    history.pop();
  } finally {
    bubble.classList.remove("pending");
  }
}

// ── events ───────────────────────────────────────────────────────────────────

composer.addEventListener("submit", async (e) => {
  e.preventDefault();
  const text = input.value.trim();
  if (!text || sendBtn.disabled) return;

  input.value = "";
  resizeInput();
  sendBtn.disabled = true;
  await sendMessage(text);
  sendBtn.disabled = false;
  input.focus();
});

input.addEventListener("keydown", (e) => {
  if (e.key === "Enter" && !e.shiftKey) {
    e.preventDefault();
    composer.requestSubmit();
  }
});

newChatBtn.addEventListener("click", () => {
  history = [];
  chat.innerHTML = "";
  showWelcome();
  input.focus();
});

// ── init ─────────────────────────────────────────────────────────────────────

checkHealth();
showWelcome();
