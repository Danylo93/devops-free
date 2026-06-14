output "ecr_registry" {
  value       = module.ecr.registry_url
  description = "URL base do ECR para usar no CI/CD"
}

output "ecr_front_repo" {
  value = module.ecr.front_repo_url
}

output "ecr_back_repo" {
  value = module.ecr.back_repo_url
}

output "argocd_url" {
  value       = "http://${module.compute.control_plane_public_ip}:30808"
  description = "ArgoCD UI — senha: kubectl -n argocd get secret argocd-initial-admin-secret -o jsonpath='{.data.password}' | base64 -d"
}

output "alb_dns_name" {
  value       = module.loadbalancer.lb_dns_name
  description = "Adicione um CNAME no Cloudflare apontando para este DNS"
}

output "control_plane_public_ip" {
  value = module.compute.control_plane_public_ip
}

output "mysql_endpoint" {
  value = module.mysql.mysql_endpoint
}

output "kubeconfig_cmd" {
  value       = "ssh ec2-user@${module.compute.control_plane_public_ip} 'sudo cat /etc/rancher/k3s/k3s.yaml' | sed 's/127.0.0.1/${module.compute.control_plane_public_ip}/g' > ~/.kube/config"
  description = "Execute para copiar o kubeconfig localmente"
}
