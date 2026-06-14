output "control_plane_public_ip" {
  value = aws_instance.control_plane.public_ip
}

output "control_plane_private_ip" {
  value = aws_instance.control_plane.private_ip
}

output "workers_private_ips" {
  value = [for w in aws_instance.workers : w.private_ip]
}

# IDs de todos os nós para registrar no ALB target group
output "all_node_ids" {
  value = concat([aws_instance.control_plane.id], [for w in aws_instance.workers : w.id])
}
