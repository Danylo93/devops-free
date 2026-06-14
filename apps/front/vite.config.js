import { defineConfig } from "vite";

export default defineConfig({
  server: {
    proxy: {
      // Em produção o Ingress roteia /api para o service back;
      // em dev o proxy reproduz o mesmo comportamento.
      "/api": "http://localhost:18080",
    },
  },
});
