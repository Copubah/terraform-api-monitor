output "instance_public_ip" {
  description = "Public IP address of the API server"
  value       = aws_instance.api_server.public_ip
}

output "instance_public_dns" {
  description = "Public DNS of the API server"
  value       = aws_instance.api_server.public_dns
}

output "api_url" {
  description = "Base URL for the deployed API"
  value       = "http://${aws_instance.api_server.public_ip}"
}

output "graphql_url" {
  description = "GraphQL endpoint URL"
  value       = "http://${aws_instance.api_server.public_ip}/graphql"
}

output "vpc_id" {
  description = "ID of the created VPC"
  value       = aws_vpc.main.id
}

output "ssh_command" {
  description = "SSH command to connect to the server (requires key_name to be set)"
  value       = "ssh -i <your-key.pem> ubuntu@${aws_instance.api_server.public_ip}"
}
