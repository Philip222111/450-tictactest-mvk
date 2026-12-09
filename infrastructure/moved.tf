moved {
  from = data.aws_vpc.default
  to   = module.tictactest.data.aws_vpc.default
}

moved {
  from = data.aws_subnets.default
  to   = module.tictactest.data.aws_subnets.default
}

moved {
  from = data.aws_subnet.selected
  to   = module.tictactest.data.aws_subnet.selected
}

moved {
  from = data.aws_ami.linux
  to   = module.tictactest.data.aws_ami.linux
}

moved {
  from = aws_key_pair.ssh
  to   = module.tictactest.aws_key_pair.ssh[0]
}

moved {
  from = aws_security_group.ssh
  to   = module.tictactest.aws_security_group.ssh
}

moved {
  from = aws_instance.app
  to   = module.tictactest.aws_instance.app
}

moved {
  from = data.aws_iam_instance_profile.lab
  to   = module.tictactest.data.aws_iam_instance_profile.lab
}

moved {
  from = aws_eip.web
  to   = module.tictactest.aws_eip.web
}

moved {
  from = aws_eip_association.web
  to   = module.tictactest.aws_eip_association.web
}

moved {
  from = aws_s3_bucket_public_access_block.artifacts
  to   = module.tictactest.aws_s3_bucket_public_access_block.artifacts
}

moved {
  from = aws_s3_bucket_versioning.artifacts
  to   = module.tictactest.aws_s3_bucket_versioning.artifacts
}

moved {
  from = aws_s3_bucket_server_side_encryption_configuration.artifacts
  to   = module.tictactest.aws_s3_bucket_server_side_encryption_configuration.artifacts
}

moved {
  from = aws_ssm_document.runtime
  to   = module.tictactest.aws_ssm_document.runtime
}

moved {
  from = aws_ssm_association.runtime
  to   = module.tictactest.aws_ssm_association.runtime
}
