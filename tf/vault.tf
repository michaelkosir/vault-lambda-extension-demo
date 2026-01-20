data "aws_vpc" "default" {
  region = var.aws_region

  filter {
    name   = "tag:Name"
    values = ["default"]
  }
}

data "aws_subnet" "public" {
  filter {
    name   = "vpc-id"
    values = [data.aws_vpc.default.id]
  }

  filter {
    name   = "tag:Name"
    values = ["*-public-*"]
  }
}

module "vault" {
  source = "./vault"

  name       = "lambda"
  aws_region = var.aws_region
  vpc_id     = data.aws_vpc.default.id
  subnet_id  = data.aws_subnet.public.id

  user_data = templatefile("${path.module}/files/cloud-config.yml.tftpl", {
    lambda_role_arn = aws_iam_role.lambda.arn
    vpc_cidr        = data.aws_vpc.default.cidr_block
  })
}

output "session_manager_connect_command" {
  description = "AWS CLI command to connect to the instance via Session Manager"
  value       = "aws ssm start-session --target ${module.vault.instance_id} --region ${var.aws_region}"
}
