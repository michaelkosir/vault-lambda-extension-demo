output "public_ip" {
  description = "Public IPv4 address of the Vault EC2 instance"
  value       = aws_instance.vault.public_ip
}

output "private_ip" {
  description = "Private IPv4 address of the Vault EC2 instance"
  value       = aws_instance.vault.private_ip
}

output "instance_id" {
  description = "The ID of the Vault EC2 instance"
  value       = aws_instance.vault.id
}
