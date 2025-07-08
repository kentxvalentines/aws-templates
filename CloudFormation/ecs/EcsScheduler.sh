#!/bin/bash
# ECS Scheduler Deployment Script

#!/bin/bash
# =============================================================================
# ECS Scheduler Deployment Script
# =============================================================================
#
# Description:
#   This script deploys the ECS Scheduler CloudFormation stack that enables
#   automatic starting and stopping of ECS services based on tag values.
#   The scheduler supports custom hours through tags like 'schedulestart:8'
#   and 'schedulestop:18'.
#
# Parameters:
#   1. S3_BUCKET_NAME - Name of the S3 bucket to store CloudFormation artifacts
#      This bucket must be in the same region as the deployment.
#      If the bucket doesn't exist, the script will attempt to create it.
#
#   2. AWS_REGION - AWS region for deployment (e.g., us-east-1, ap-southeast-1)
#      All resources will be created in this region.
#
# Usage Example:
#   ./deploy-ecs-scheduler.sh my-cfn-templates-bucket ap-southeast-1
#
# =============================================================================

# Check if required parameters are provided
if [ "$#" -lt 2 ]; then
    echo "Error: Missing required parameters"
    echo ""
    echo "Usage: $0 <s3-bucket-name> <aws-region>"
    echo ""
    echo "Parameters:"
    echo "  <s3-bucket-name>  - Name of the S3 bucket to store CloudFormation artifacts"
    echo "                      The bucket will be created if it doesn't exist"
    echo "  <aws-region>      - AWS region for deployment (e.g., us-east-1, ap-southeast-1)"
    echo ""
    echo "Example: $0 my-cfn-templates-bucket ap-southeast-1"
    exit 1
fi

# Configuration
CFN_BUCKET=$1
REGION=$2

# Fixed configuration
STACK_NAME="EcsScheduler"
TEMPLATE_PATH="EcsScheduler.yaml"
TIMEZONE="Asia/Kuala_Lumpur"
DYNAMODB_TABLE="ECSServiceTaskCounts"

# Ensure the S3 bucket exists
echo "Checking if S3 bucket exists..."
if ! aws s3 ls s3://$CFN_BUCKET --region $REGION &> /dev/null; then
  echo "Creating S3 bucket: $CFN_BUCKET"
  aws s3 mb s3://$CFN_BUCKET --region $REGION
else
  echo "S3 bucket already exists"
fi

# Package the CloudFormation template
echo "Packaging CloudFormation template..."
TEMP_DIR=$(mktemp -d)
aws cloudformation package \
  --template-file $TEMPLATE_PATH \
  --s3-bucket $CFN_BUCKET \
  --s3-prefix ecs \
  --output-template-file $TEMP_DIR/packaged-template.yaml \
  --region $REGION

# Deploy the CloudFormation stack
echo "Deploying CloudFormation stack: $STACK_NAME..."
aws cloudformation deploy \
  --template-file $TEMP_DIR/packaged-template.yaml \
  --stack-name $STACK_NAME \
  --capabilities CAPABILITY_IAM \
  --parameter-overrides \
      TimeZone=$TIMEZONE \
      DynamoDBTableName=$DYNAMODB_TABLE \
  --region $REGION

# Wait for stack creation to complete
echo "Waiting for stack creation to complete..."
aws cloudformation wait stack-create-complete \
  --stack-name $STACK_NAME \
  --region $REGION

# Display stack outputs
echo "Deployment complete. Stack outputs:"
aws cloudformation describe-stacks \
  --stack-name $STACK_NAME \
  --query "Stacks[0].Outputs" \
  --region $REGION

# Cleanup
rm -rf $TEMP_DIR
echo "Temporary files cleaned up"

echo "ECS Scheduler deployment complete!"