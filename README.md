# HashiCorp Vault Lambda Extension Demo

This repository demonstrates how to use the [HashiCorp Vault Lambda Extension](https://github.com/hashicorp/vault-lambda-extension) to securely retrieve secrets from Vault within AWS Lambda functions. The demo uses Terraform to provision a complete end-to-end setup including a Vault server on EC2 and a Lambda function configured to authenticate and fetch secrets.

## Overview

The Vault Lambda Extension allows Lambda functions to retrieve secrets from HashiCorp Vault without embedding long-lived credentials in your code or environment variables. It supports two modes of operation:

- **File Mode**: Extension writes secrets to `/tmp` directory during Lambda initialization
- **Proxy Mode**: Extension runs a local HTTP proxy server that Lambda functions can query

This demo showcases both modes using a Go-based Lambda function that authenticates to Vault using AWS IAM authentication.

## Security Considerations

⚠️ **This is a demo setup** - not production-ready:

- Vault is running in single-node mode without TLS
- Auto-unseal is not configured
- Vault credentials are stored in plain text on the EC2 instance
- Network security groups allow broad access

## Prerequisites

- [Terraform](https://www.terraform.io/downloads) >= 1.0
- [Go](https://golang.org/dl/) >= 1.21
- [AWS CLI](https://aws.amazon.com/cli/) configured with appropriate credentials
- An AWS account with permissions to create VPC, EC2, Lambda, and IAM resources

## Quick Start

### 1. Clone the Repository

```bash
git clone <repository-url>
cd vault-aws-lambda
```

### 2. Deploy Infrastructure

```bash
cd tf
terraform init
terraform apply
```

This will:

- Create an EC2 instance running Vault in dev-like mode
- Initialize Vault with AWS auth method enabled
- Create a Lambda function with the Vault extension layer
- Configure IAM roles and VPC networking
- Store test secrets in Vault at `kv/path/to/secret`

### 3. Invoke the Lambda Function

```bash
aws lambda invoke \
  --function-name vault-lambda-example \
  --region $AWS_REGION \
  response.json
```

### 4. View Logs

Check CloudWatch Logs to see the Lambda function successfully retrieving secrets via both file and proxy modes:

```bash
aws logs tail /aws/lambda/vault-lambda-example --follow
```

## How It Works

### Vault Setup

The Terraform configuration automatically:

1. **Installs Vault** on an Amazon Linux 2023 EC2 instance
2. **Initializes and unseals** Vault automatically
3. **Enables KV v2 secrets engine** and stores sample secrets
4. **Configures AWS auth method** for Lambda IAM role-based authentication
5. **Creates a Vault policy** allowing read access to specific secret paths

## Code Example

The demo Lambda function ([src/main.go](src/main.go)) demonstrates both modes:

```go
// File Mode - Read from disk
file, err := ReadSecrets("/tmp/vault/secret.json")
if err != nil {
    log.Printf("[file] Error reading secrets: %v", err)
    return err
}
log.Printf("[file] Successfully read secrets: %+v", file)

// Proxy Mode - Query local proxy
proxy, err := GetSecrets("kv", "path/to/secret")
if err != nil {
    log.Printf("[proxy] Error reading secrets: %v", err)
    return err
}
log.Printf("[proxy] Successfully read secrets: %+v", proxy)
```

## Cleanup

To destroy all resources:

```bash
cd tf
terraform destroy
```

## Useful Resources

- [Vault Lambda Extension Documentation](https://github.com/hashicorp/vault-lambda-extension)
- [AWS Authentication Method](https://developer.hashicorp.com/vault/docs/auth/aws)
- [Lambda Extensions API](https://docs.aws.amazon.com/lambda/latest/dg/runtimes-extensions-api.html)
- [Vault KV Secrets Engine](https://developer.hashicorp.com/vault/docs/secrets/kv/kv-v2)

## Sample Output

```
2026/01/20 20:00:02 Starting Lambda function

2026/01/20 20:00:02 [file] Successfully read secrets: &{
    RequestID:43640fa8-96f3-01ad-455a-b37f9c506c60 
    LeaseID:<nil>
    LeaseDuration:0 
    Renewable:false 
    Data:map[
        data:map[
            fizz:buzz
            foo:bar
            hello:world
            ping:pong
        ]
        metadata:map[
            created_time:2026-01-20T19:50:35.831517426Z
            custom_metadata:<nil>
            deletion_time:<nil>
            destroyed:false 
            version:1
        ]
    ]
    Warnings:[] 
    Auth:<nil> 
    WrapInfo:<nil> 
    MountType:kv
}

2026/01/20 20:00:02 [proxy] Successfully read secrets: &{
    Data:map[
        fizz:buzz
        foo:bar
        hello:world
        ping:pong
    ]
    VersionMetadata:0xc000079900 
    CustomMetadata:map[] 
    Raw:0xc0001b0bd0
}

2026/01/20 20:00:02 Stopping Lambda function
```
