#!/usr/bin/env bash
# Bootstrap pós-provisioning: kubeconfig + secret da API Claude + deploy das apps.
# Uso:  ANTHROPIC_API_KEY=sk-ant-... ./scripts/bootstrap-cluster.sh
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
SSH_KEY="${SSH_KEY:-$HOME/.ssh/k3s-key.pem}"
KUBECONFIG_OUT="${KUBECONFIG_OUT:-$HOME/.kube/config-devops-free}"

cd "$ROOT/iac/components/terraform/compute"
terraform workspace select dev >/dev/null
IP="$(terraform output -raw control_plane_public_ip)"
echo "→ control-plane: $IP"

# kubeconfig em arquivo dedicado (não sobrescreve ~/.kube/config)
mkdir -p "$(dirname "$KUBECONFIG_OUT")"
ssh -i "$SSH_KEY" -o StrictHostKeyChecking=accept-new ec2-user@"$IP" \
  'sudo cat /etc/rancher/k3s/k3s.yaml' | sed "s/127.0.0.1/$IP/g" > "$KUBECONFIG_OUT"
export KUBECONFIG="$KUBECONFIG_OUT"
echo "→ kubeconfig salvo em $KUBECONFIG_OUT"

kubectl get nodes

# Secret da API Claude (o /api/chat responde 503 sem ele)
if [ -n "${ANTHROPIC_API_KEY:-}" ]; then
  kubectl create secret generic anthropic \
    --from-literal=api-key="$ANTHROPIC_API_KEY" \
    --dry-run=client -o yaml | kubectl apply -f -
  echo "→ secret 'anthropic' criado/atualizado"
else
  echo "⚠ ANTHROPIC_API_KEY não definida — pulei o secret; crie depois com:"
  echo "  kubectl create secret generic anthropic --from-literal=api-key=sk-ant-..."
fi

kubectl apply -f "$ROOT/gitops/manifests/"
kubectl rollout status deploy/front deploy/back --timeout=180s

echo
echo "✓ Apps no ar. Smoke test:"
cd "$ROOT/iac/components/terraform/loadbalancer"
terraform workspace select dev >/dev/null
ALB="$(terraform output -raw lb_dns_name)"
echo "  front:  http://$ALB/"
echo "  health: http://$ALB/api/health"
echo "  ArgoCD: http://$IP:30808  (senha: ssh ec2-user@$IP \"sudo kubectl -n argocd get secret argocd-initial-admin-secret -o jsonpath='{.data.password}' | base64 -d\")"
