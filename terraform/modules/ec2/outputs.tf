output "public_ip" {
  description = "Public IP of EC2 instance"
  value       = aws_eip.ec2_eip.public_ip
}

output "instance_id" {
  description = "EC2 instance ID"
  value       = aws_instance.main.id
}

output "security_group_id" {
  description = "Security group ID"
  value       = aws_security_group.ec2_sg.id
}
