output "mysql_endpoint" {
  value = aws_db_instance.this.endpoint
}

output "mysql_address" {
  value = aws_db_instance.this.address
}
