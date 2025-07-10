#!/bin/bash

# Script to deploy WordPress on ECS CloudFormation stack

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Default values
STACK_NAME="WordPress-ECS-Stack"
REGION=$(aws configure get region)
if [ -z "$REGION" ]; then
    REGION="us-east-1"
fi

# Help function
function show_help {
    echo -e "${YELLOW}Usage:${NC} $0 [options]"
    echo ""
    echo "Options:"
    echo "  -s, --stack-name NAME    CloudFormation stack name (default: WordPress-ECS-Stack)"
    echo "  -r, --region REGION      AWS region (default: from AWS CLI config, or us-east-1)"
    echo "  -v, --vpc-id VPC_ID      VPC ID"
    echo "  -p, --pub-subnets IDS    Comma-separated list of public subnet IDs (minimum 2)"
    echo "  -i, --priv-subnet1 ID    Private subnet 1 ID (AZ-1)"
    echo "  -d, --domain DOMAIN      Domain name for WordPress"
    echo "  -u, --db-user USER       Database username (used for RDS master account)"
    echo "  -z, --hosted-zone ID     Optional Route53 Hosted Zone ID for DNS validation"
    echo "  -h, --help               Show this help message"
    echo ""
    echo "Example:"
    echo "  $0 --stack-name MyWordPress --vpc-id vpc-1234abcd \\"
    echo "     --pub-subnets subnet-abcd1234,subnet-efgh5678 \\"
    echo "     --priv-subnet1 subnet-ijkl9012 --domain mysite.example.com \\"
    echo "     --db-user wordpress --db-password mysecurepassword"
}

# Parse command line arguments
while [[ $# -gt 0 ]]; do
    key="$1"
    case $key in
        -s|--stack-name)
            STACK_NAME="$2"
            shift 2
            ;;
        -r|--region)
            REGION="$2"
            shift 2
            ;;
        -v|--vpc-id)
            VPC_ID="$2"
            shift 2
            ;;
        -p|--pub-subnets)
            PUBLIC_SUBNETS="$2"
            shift 2
            ;;
        -i|--priv-subnet1)
            PRIVATE_SUBNET1="$2"
            shift 2
            ;;
        -d|--domain)
            DOMAIN_NAME="$2"
            shift 2
            ;;
        -u|--db-user)
            DB_USER="$2"
            shift 2
            ;;
        -z|--hosted-zone)
            HOSTED_ZONE_ID="$2"
            shift 2
            ;;
        -h|--help)
            show_help
            exit 0
            ;;
        *)
            echo -e "${RED}Error:${NC} Unknown option $1"
            show_help
            exit 1
            ;;
    esac
done

# Check required parameters
MISSING_PARAMS=0
if [ -z "$VPC_ID" ]; then
    echo -e "${RED}Error:${NC} VPC ID is required"
    MISSING_PARAMS=1
fi
if [ -z "$PUBLIC_SUBNETS" ]; then
    echo -e "${RED}Error:${NC} Public subnets are required (comma-separated list)"
    MISSING_PARAMS=1
fi
if [ -z "$PRIVATE_SUBNET1" ]; then
    echo -e "${RED}Error:${NC} Private Subnet 1 ID is required"
    MISSING_PARAMS=1
fi
if [ -z "$DOMAIN_NAME" ]; then
    echo -e "${RED}Error:${NC} Domain name is required"
    MISSING_PARAMS=1
fi
if [ -z "$DB_USER" ]; then
    echo -e "${YELLOW}Warning:${NC} Database user not specified, using default 'wordpress'"
    DB_USER="wordpress"
fi
if [ $MISSING_PARAMS -eq 1 ]; then
    echo ""
    show_help
    exit 1
fi

# Confirm deployment
echo -e "${YELLOW}You are about to deploy the WordPress ECS stack with these parameters:${NC}"
echo "  Stack Name: $STACK_NAME"
echo "  Region: $REGION"
echo "  VPC ID: $VPC_ID"
echo "  Public Subnets: $PUBLIC_SUBNETS"
echo "  Private Subnet 1 (AZ-1): $PRIVATE_SUBNET1"
echo "  Domain Name: $DOMAIN_NAME"
echo "  Database User: $DB_USER (will be used for RDS master account)"
if [ -n "$HOSTED_ZONE_ID" ]; then
    echo "  Route53 Hosted Zone ID: $HOSTED_ZONE_ID (will be used for ACM validation)"
fi
echo ""
read -p "Do you want to continue? (y/n) " -n 1 -r
echo ""
if [[ ! $REPLY =~ ^[Yy]$ ]]; then
    echo -e "${RED}Deployment cancelled${NC}"
    exit 1
fi

# Build parameters string
PARAMETERS="ParameterKey=VpcId,ParameterValue=$VPC_ID \
    ParameterKey=PublicSubnetIds,ParameterValue=\"$PUBLIC_SUBNETS\" \
    ParameterKey=PrivateSubnet1,ParameterValue=$PRIVATE_SUBNET1 \
    ParameterKey=DomainName,ParameterValue=$DOMAIN_NAME \
    ParameterKey=DatabaseUser,ParameterValue=$DB_USER \
    ParameterKey=HostedZoneId,ParameterValue=$HOSTED_ZONE_ID"

# Deploy stack
echo -e "${YELLOW}Deploying CloudFormation stack...${NC}"
aws cloudformation create-stack \
    --stack-name "$STACK_NAME" \
    --template-body file://wordpress-ecs-stack.yaml \
    --parameters $PARAMETERS \
    --capabilities CAPABILITY_IAM \
    --region "$REGION"

# Print deployment status
echo -e "\n${YELLOW}Stack deployment status:${NC}"
aws cloudformation describe-stacks \
    --stack-name "$STACK_NAME" \
    --region "$REGION" \
    --query "Stacks[0].StackStatus" \
    --output text

# Print recent events
echo -e "\n${YELLOW}Recent stack events:${NC}"
aws cloudformation describe-stack-events \
    --stack-name "$STACK_NAME" \
    --region "$REGION" \
    --query "StackEvents[0:10].{Time:Timestamp, Resource:LogicalResourceId, Status:ResourceStatus, Reason:ResourceStatusReason}" \
    --output table

if [ $? -eq 0 ]; then
    echo -e "${GREEN}Stack creation initiated successfully!${NC}"
    echo -e "${YELLOW}Stack is being created. You can monitor the status in the AWS CloudFormation console.${NC}"
    echo "Once complete, you will need to:"
    echo "1. Create a CNAME record for your domain pointing to the ALB DNS name"
    echo "2. Complete the WordPress installation by visiting your domain"
else
    echo -e "${RED}Failed to create stack. Check the error message above.${NC}"
    exit 1
fi

# Wait for stack creation to complete
echo -e "${YELLOW}Waiting for stack creation to complete...${NC}"
aws cloudformation wait stack-create-complete --stack-name "$STACK_NAME" --region "$REGION"

if [ $? -eq 0 ]; then
    echo -e "${GREEN}Stack creation completed successfully!${NC}"
    
    # Get the outputs
    ALB_DNS=$(aws cloudformation describe-stacks --stack-name "$STACK_NAME" --region "$REGION" \
        --query "Stacks[0].Outputs[?OutputKey=='LoadBalancerDNS'].OutputValue" --output text)
    WORDPRESS_URL=$(aws cloudformation describe-stacks --stack-name "$STACK_NAME" --region "$REGION" \
        --query "Stacks[0].Outputs[?OutputKey=='WordPressURL'].OutputValue" --output text)
    
    echo -e "${GREEN}Deployment complete!${NC}"
    echo "Load Balancer DNS: $ALB_DNS"
    echo "WordPress URL: $WORDPRESS_URL"
    echo ""
    echo "Next steps:"
    echo "1. Create a CNAME record for $DOMAIN_NAME pointing to $ALB_DNS"
    echo "2. Validate the ACM certificate (follow the instructions in the AWS console)"
    echo "3. Access your WordPress site at $WORDPRESS_URL once DNS propagates"
else
    echo -e "${RED}Stack creation failed or timed out. Check the AWS CloudFormation console for details.${NC}"
    exit 1
fi
