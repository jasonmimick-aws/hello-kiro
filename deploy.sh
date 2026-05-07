#!/bin/bash
# ============================================================
# Deploy AWS News & Weather Dashboard to AWS
# Prerequisites: AWS CLI configured with valid credentials
# ============================================================

set -e

STACK_NAME="aws-news-dashboard"
REGION="${AWS_REGION:-us-east-1}"
TEMPLATE_FILE="template.yaml"

echo "======================================"
echo " AWS News & Weather Dashboard Deploy"
echo "======================================"
echo ""
echo "Region: $REGION"
echo "Stack:  $STACK_NAME"
echo ""

# Step 1: Deploy CloudFormation stack
echo "[1/3] Deploying CloudFormation stack..."
aws cloudformation deploy \
  --template-file "$TEMPLATE_FILE" \
  --stack-name "$STACK_NAME" \
  --region "$REGION" \
  --no-fail-on-empty-changeset

# Step 2: Get outputs
echo ""
echo "[2/3] Getting stack outputs..."
BUCKET_NAME=$(aws cloudformation describe-stacks \
  --stack-name "$STACK_NAME" \
  --region "$REGION" \
  --query 'Stacks[0].Outputs[?OutputKey==`S3BucketName`].OutputValue' \
  --output text)

DISTRIBUTION_ID=$(aws cloudformation describe-stacks \
  --stack-name "$STACK_NAME" \
  --region "$REGION" \
  --query 'Stacks[0].Outputs[?OutputKey==`CloudFrontDistributionId`].OutputValue' \
  --output text)

WEBSITE_URL=$(aws cloudformation describe-stacks \
  --stack-name "$STACK_NAME" \
  --region "$REGION" \
  --query 'Stacks[0].Outputs[?OutputKey==`WebsiteURL`].OutputValue' \
  --output text)

# Step 3: Upload index.html to S3
echo ""
echo "[3/3] Uploading website files to S3..."
aws s3 cp index.html "s3://$BUCKET_NAME/index.html" \
  --content-type "text/html" \
  --region "$REGION"

# Invalidate CloudFront cache
echo ""
echo "Invalidating CloudFront cache..."
aws cloudfront create-invalidation \
  --distribution-id "$DISTRIBUTION_ID" \
  --paths "/*" \
  --query 'Invalidation.Id' \
  --output text

echo ""
echo "======================================"
echo " Deployment Complete!"
echo "======================================"
echo ""
echo " Website URL: $WEBSITE_URL"
echo " S3 Bucket:   $BUCKET_NAME"
echo " CloudFront:  $DISTRIBUTION_ID"
echo ""
echo " Note: CloudFront may take 5-10 minutes"
echo " to fully propagate after first deploy."
echo "======================================"
