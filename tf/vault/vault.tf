data "aws_caller_identity" "current" {}

#
# IAM Role and Instance Profile
# 
data "aws_iam_policy_document" "vault" {
  statement {
    sid    = "VaultIAMAuthVerification"
    effect = "Allow"
    actions = [
      "iam:GetRole"
    ]
    resources = [
      "arn:aws:iam::${data.aws_caller_identity.current.account_id}:role/*",
    ]
  }

  statement {
    sid       = "VaultSTSIdentityCheck"
    effect    = "Allow"
    actions   = ["sts:GetCallerIdentity"]
    resources = ["*"]
  }
}

resource "aws_iam_policy" "vault" {
  name        = "vault-${var.name}"
  description = "Permissions for Vault to verify IAM identities"
  policy      = data.aws_iam_policy_document.vault.json
}

resource "aws_iam_role" "vault" {
  name = "vault-${var.name}"
  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect = "Allow"
      Principal = {
        Service = "ec2.amazonaws.com"
      }
      Action = "sts:AssumeRole"
    }]
  })
}

resource "aws_iam_role_policy_attachment" "vault" {
  role       = aws_iam_role.vault.name
  policy_arn = aws_iam_policy.vault.arn
}

resource "aws_iam_role_policy_attachment" "ssm" {
  role       = aws_iam_role.vault.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore"
}

resource "aws_iam_instance_profile" "vault" {
  name = "vault-${var.name}"
  role = aws_iam_role.vault.name
}

#
# Security Group and Rules
# 
resource "aws_security_group" "vault" {
  name        = "vault-${var.name}"
  description = "Security group for Vault EC2 instance"
  vpc_id      = var.vpc_id

  tags = {
    Name = "vault-${var.name}"
  }
}

resource "aws_vpc_security_group_ingress_rule" "vault" {
  security_group_id = aws_security_group.vault.id
  description       = "Allow Vault API port 8200"

  from_port   = 8200
  to_port     = 8200
  ip_protocol = "tcp"
  cidr_ipv4   = "0.0.0.0/0"
}

resource "aws_vpc_security_group_egress_rule" "vault" {
  security_group_id = aws_security_group.vault.id
  description       = "Allow all outbound traffic"

  ip_protocol = "-1"
  cidr_ipv4   = "0.0.0.0/0"
}

#
# EC2 Instance
# 
resource "aws_instance" "vault" {
  ami                    = data.aws_ami.al2023_arm64.id
  instance_type          = "t4g.micro"
  subnet_id              = var.subnet_id
  vpc_security_group_ids = [aws_security_group.vault.id]
  user_data              = var.user_data
  iam_instance_profile   = aws_iam_instance_profile.vault.name

  associate_public_ip_address = true

  metadata_options {
    http_endpoint               = "enabled"
    http_tokens                 = "required"
    http_put_response_hop_limit = 1
    instance_metadata_tags      = "enabled"
  }

  root_block_device {
    volume_type           = "gp3"
    volume_size           = 8
    delete_on_termination = true
    encrypted             = true
  }

  tags = {
    Name = "vault-${var.name}"
  }
}
