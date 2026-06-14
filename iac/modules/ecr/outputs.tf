output "registry_url" {
  value       = "${data.aws_caller_identity.current.account_id}.dkr.ecr.${data.aws_region.current.name}.amazonaws.com"
  description = "URL base do ECR (sem repo name)"
}

output "front_repo_url" {
  value = aws_ecr_repository.front.repository_url
}

output "back_repo_url" {
  value = aws_ecr_repository.back.repository_url
}
