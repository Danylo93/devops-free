output "lb_dns_name" {
  value       = aws_lb.this.dns_name
  description = "Adicione um CNAME no Cloudflare apontando para este DNS"
}
