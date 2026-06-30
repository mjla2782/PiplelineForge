#!/usr/bin/env bash
set -euo pipefail

ENVIRONMENT="${1:-dev}"
AWS_REGION="${2:-us-east-1}"
PROJECT_PREFIX="pf"

echo "==> Bootstrapping environment: ${ENVIRONMENT}"
echo "==> Region: ${AWS_REGION}"

SUFFIX=$(openssl rand -hex 4)
STATE_BUCKET="tfstate-${PROJECT_PREFIX}-${ENVIRONMENT}-${SUFFIX}"
LOCK_TABLE="terraform-locks-${ENVIRONMENT}"

echo "==> Creating state bucket: ${STATE_BUCKET}"
aws s3api create-bucket \
  --bucket "${STATE_BUCKET}" \
  --region "${AWS_REGION}" \
  --create-bucket-configuration LocationConstraint="${AWS_REGION}" 2>/dev/null || \
  echo "Bucket may already exist or suffix collision."

aws s3api put-bucket-versioning \
  --bucket "${STATE_BUCKET}" \
  --versioning-configuration Status=Enabled

aws s3api put-bucket-encryption \
  --bucket "${STATE_BUCKET}" \
  --server-side-encryption-configuration \
  '{"Rules":[{"ApplyServerSideEncryptionByDefault":{"SSEAlgorithm":"AES256"}}]}'

aws s3api put-public-access-block \
  --bucket "${STATE_BUCKET}" \
  --public-access-block-configuration \
  "BlockPublicAcls=true,IgnorePublicAcls=true,BlockPublicPolicy=true,RestrictPublicBuckets=true"

echo "==> Creating lock table: ${LOCK_TABLE}"
aws dynamodb create-table \
  --table-name "${LOCK_TABLE}" \
  --attribute-definitions AttributeName=LockID,AttributeType=S \
  --key-schema AttributeName=LockID,KeyType=HASH \
  --billing-mode PAY_PER_REQUEST \
  --region "${AWS_REGION}" 2>/dev/null || echo "Table may already exist."

mkdir -p "environments/${ENVIRONMENT}/aws"
cat > "environments/${ENVIRONMENT}/aws/backend.hcl" << BACKEND
bucket         = "${STATE_BUCKET}"
key            = "terraform.tfstate"
region         = "${AWS_REGION}"
dynamodb_table = "${LOCK_TABLE}"
encrypt        = true
BACKEND

cat > "environments/${ENVIRONMENT}/aws/terraform.tfvars" << TFVARS
environment           = "${ENVIRONMENT}"
region                = "${AWS_REGION}"
vpc_cidr              = "10.0.0.0/16"
az_count              = 2
single_nat_gateway    = true
enable_flow_logs      = true
enable_vpc_endpoints  = false
instance_type         = "t3.medium"
asg_min_size          = 1
asg_max_size          = 3
asg_desired_capacity  = 1
TFVARS

echo ""
echo "========================================"
echo " Bootstrap complete!"
echo " Environment:  ${ENVIRONMENT}"
echo " State bucket: ${STATE_BUCKET}"
echo " Lock table:   ${LOCK_TABLE}"
echo " Region:       ${AWS_REGION}"
echo "========================================"
echo ""
echo "Next steps:"
echo "  1. cd environments/${ENVIRONMENT}/aws/"
echo "  2. terraform init -reconfigure -backend-config=backend.hcl"
echo "  3. terraform plan"
echo "  4. terraform apply"