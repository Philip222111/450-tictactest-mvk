data "aws_caller_identity" "current" {}

module "tictactest" {
  source = "../../modules/tictactest"

  environment         = "prod"
  ami_id              = var.ami_id
  instance_type       = var.instance_type
  instance_name       = "tictactest-prod"
  ssh_public_key_path = null
  allowed_ssh_cidr    = null
  web_allowed_cidrs   = var.web_allowed_cidrs
  subnet_id           = var.subnet_id
  artifact_bucket     = "tictactest-prod-${data.aws_caller_identity.current.account_id}-${var.aws_region}"
}
