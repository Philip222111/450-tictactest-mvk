terraform {
  backend "s3" {
    key          = "tictactest/prod/terraform.tfstate"
    encrypt      = true
    use_lockfile = true
  }
}
