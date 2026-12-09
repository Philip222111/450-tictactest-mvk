output "aws_region" {
  value = var.aws_region
}

output "web_url" {
  value = module.tictactest.web_url
}

output "security_group_id" {
  value = module.tictactest.security_group_id
}

output "instance_id" {
  value = module.tictactest.instance_id
}

output "public_ipv4" {
  value = module.tictactest.public_ipv4
}

output "public_dns" {
  value = module.tictactest.public_dns
}

output "ssh_command" {
  value = module.tictactest.ssh_command
}

output "console_url" {
  value = module.tictactest.console_url
}

output "backend_version_url" {
  value = module.tictactest.backend_version_url
}

output "frontend_version_url" {
  value = module.tictactest.frontend_version_url
}

output "artifact_bucket" {
  value = module.tictactest.artifact_bucket
}
