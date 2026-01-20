data "aws_subnet" "private" {
  filter {
    name   = "vpc-id"
    values = [data.aws_vpc.default.id]
  }

  filter {
    name   = "tag:Name"
    values = ["*-private-*"]
  }
}

resource "aws_iam_role" "lambda" {
  name = "vault-lambda-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Action = "sts:AssumeRole"
      Effect = "Allow"
      Principal = {
        Service = "lambda.amazonaws.com"
      }
    }]
  })
}

resource "aws_iam_role_policy_attachment" "lambda_basic" {
  role       = aws_iam_role.lambda.name
  policy_arn = "arn:aws:iam::aws:policy/service-role/AWSLambdaBasicExecutionRole"
}

resource "aws_iam_role_policy_attachment" "lambda_vpc_access" {
  role       = aws_iam_role.lambda.name
  policy_arn = "arn:aws:iam::aws:policy/service-role/AWSLambdaVPCAccessExecutionRole"
}

resource "aws_security_group" "lambda" {
  name        = "vault-lambda-sg"
  description = "Allow Lambda to reach Vault"
  vpc_id      = data.aws_vpc.default.id
}

resource "aws_vpc_security_group_egress_rule" "lambda" {
  security_group_id = aws_security_group.lambda.id
  description       = "Allow all outbound traffic"

  ip_protocol = "-1"
  cidr_ipv4   = "0.0.0.0/0"
}

resource "null_resource" "lambda_build" {
  triggers = {
    src_hash = sha256(join("", [for f in fileset("../src", "**") : filesha256("../src/${f}")]))
  }

  provisioner "local-exec" {
    command     = "GOOS=linux GOARCH=amd64 CGO_ENABLED=0 go build -o ../bin/bootstrap main.go"
    working_dir = "../src"
  }
}

data "archive_file" "lambda_zip" {
  depends_on = [null_resource.lambda_build]

  type        = "zip"
  source_file = "../bin/bootstrap"
  output_path = "../bin/bootstrap.zip"
}

resource "aws_lambda_function" "this" {
  function_name    = "vault-lambda-example"
  description      = "Lambda function for vault-aws-lambda project"
  handler          = "bootstrap"
  runtime          = "provided.al2023"
  architectures    = ["x86_64"]
  layers           = ["arn:aws:lambda:${var.aws_region}:634166935893:layer:${var.vault_lambda_extension}"]
  role             = aws_iam_role.lambda.arn
  filename         = data.archive_file.lambda_zip.output_path
  source_code_hash = data.archive_file.lambda_zip.output_base64sha256

  vpc_config {
    subnet_ids         = [data.aws_subnet.private.id]
    security_group_ids = [aws_security_group.lambda.id]
  }

  environment {
    variables = {
      VLE_VAULT_ADDR = "http://${module.vault.private_ip}:8200"

      VAULT_ADDR          = "http://localhost:8200"
      VAULT_AUTH_PROVIDER = "aws"
      VAULT_AUTH_ROLE     = "vault-lambda"
      // VAULT_NAMESPACE     = "admin"

      // Automatically store Vault secrets in files
      // VAULT_SECRET_PATH_<NAME>
      // VAULT_SECRET_FILE_<NAME>
      VAULT_SECRET_PATH_STATIC = "kv/data/path/to/secret"
      VAULT_SECRET_FILE_STATIC = "/tmp/vault/secret.json"
    }
  }
}
