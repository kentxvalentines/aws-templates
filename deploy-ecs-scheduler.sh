#!/bin/bash
# ECS Scheduler Deployment Script
# Usage: ./deploy-ecs-scheduler.sh <s3-bucket-name> <aws-region>

# Check if required parameters are provided
if [ "$#" -lt 2 ]; then
    echo "Usage: $0 <s3-bucket-name> <aws-region>"
    echo "Example: $0 my-cfn-templates-bucket ap-southeast-1"
    exit 1
fi

# Configuration from parameters
CFN_BUCKET="$1"
REGION="$2"

# Fixed configuration
STACK_NAME="EcsScheduler"
TEMPLATE_PATH="CloudFormation/ecs/EcsScheduler.yaml"
TIMEZONE="Asia/Kuala_Lumpur"
DYNAMODB_TABLE="ECSServiceTaskCounts"

echo "Deploying ECS Scheduler with the following configuration:"
echo "S3 Bucket: $CFN_BUCKET"
echo "Region: $REGION"
echo "Stack Name: $STACK_NAME"
echo "Template Path: $TEMPLATE_PATH"
echo "Timezone: $TIMEZONE"
echo "DynamoDB Table: $DYNAMODB_TABLE"
echo ""

# Ensure the S3 bucket exists
echo "Checking if S3 bucket exists..."
if ! aws s3 ls s3://$CFN_BUCKET --region $REGION &> /dev/null; then
  echo "Creating S3 bucket: $CFN_BUCKET"
  aws s3 mb s3://$CFN_BUCKET --region $REGION
  
  # Check if bucket creation was successful
  if [ $? -ne 0 ]; then
    echo "Failed to create S3 bucket. Exiting."
    exit 1
  fi
  
  echo "S3 bucket created successfully"
else
  echo "S3 bucket already exists"
fi

# Package the CloudFormation template
echo "Packaging CloudFormation template..."
TEMP_DIR=$(mktemp -d)
aws cloudformation package \
  --template-file $TEMPLATE_PATH \
  --s3-bucket $CFN_BUCKET \
  --s3-prefix ecs-scheduler \
  --output-template-file $TEMP_DIR/packaged-template.yaml \
  --region $REGION

# Check if packaging was successful
if [ $? -ne 0 ]; then
  echo "Failed to package CloudFormation template. Exiting."
  rm -rf $TEMP_DIR
  exit 1
fi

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

# Check if deployment was successful
DEPLOY_STATUS=$?
if [ $DEPLOY_STATUS -ne 0 ]; then
  echo "Failed to deploy CloudFormation stack. Status code: $DEPLOY_STATUS"
  rm -rf $TEMP_DIR
  exit 1
fi

# Wait for stack to complete
echo "Waiting for stack creation/update to complete..."
aws cloudformation wait stack-create-complete \
  --stack-name $STACK_NAME \
  --region $REGION 2>/dev/null || \
aws cloudformation wait stack-update-complete \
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

echo ""
echo "ECS Scheduler deployment complete!"
echo ""
echo "To tag your ECS services for scheduling, use commands like:"
echo ""
echo "aws ecs tag-resource \\"
echo "  --resource-arn arn:aws:ecs:$REGION:ACCOUNT_ID:service/CLUSTER_NAME/SERVICE_NAME \\"
echo "  --tags key=schedulestart,value=8 \\"
echo "  --region $REGION"
echo ""
echo "aws ecs tag-resource \\"
echo "  --resource-arn arn:aws:ecs:$REGION:ACCOUNT_ID:service/CLUSTER_NAME/SERVICE_NAME \\"
echo "  --tags key=schedulestop,value=18 \\"
echo "  --region $REGION"
echo ""
echo "Replace ACCOUNT_ID, CLUSTER_NAME, and SERVICE_NAME with your actual values."