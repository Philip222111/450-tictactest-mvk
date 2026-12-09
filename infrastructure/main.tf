module "tictactest" {
  source = "./modules/tictactest"

  environment         = "staging"
  ami_id              = var.ami_id
  instance_type       = var.instance_type
  instance_name       = var.instance_name
  ssh_public_key_path = var.ssh_public_key_path
  allowed_ssh_cidr    = var.allowed_ssh_cidr
  web_allowed_cidrs   = var.web_allowed_cidrs
  subnet_id           = var.subnet_id
  artifact_bucket     = var.artifact_bucket
}
