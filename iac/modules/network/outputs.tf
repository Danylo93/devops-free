output "vpc_id"               { value = aws_vpc.this.id }
output "public_subnet_1_id"  { value = aws_subnet.public_1.id }
output "public_subnet_2_id"  { value = aws_subnet.public_2.id }
output "private_subnet_1_id" { value = aws_subnet.private_1.id }
output "private_subnet_2_id" { value = aws_subnet.private_2.id }
output "sg_ec2_id"           { value = aws_security_group.ec2.id }
output "sg_alb_id"           { value = aws_security_group.alb.id }
output "sg_rds_id"           { value = aws_security_group.rds.id }
