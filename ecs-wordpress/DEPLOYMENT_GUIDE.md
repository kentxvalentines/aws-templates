# WordPress on AWS ECS Deployment Guide


This guide provides detailed instructions for deploying the WordPress ECS CloudFormation stack.

## Architecture Overview

The CloudFormation template deploys the following architecture:

- **WordPress Container**: Using the official `wordpress:php8.2-fpm-alpine` image
- **Nginx Container**: Acts as a proxy with caching for static files
- **EFS**: For persistent WordPress content storage, mounted to `/var/www/html`
- **RDS MySQL**: Single instance database for WordPress
- **Application Load Balancer**: Configured with HTTPS (port 443) with automatic HTTP to HTTPS redirect
- **Security Groups**: Properly configured to restrict access

## Prerequisites

Before deployment, ensure you have:

1. AWS CLI configured with appropriate permissions
2. A registered domain name
3. An existing VPC with the following components:
   - Public subnets in AZ-1 and AZ-2 for the ALB
   - Private subnet in AZ-1 for ECS, RDS, and EFS
   - Internet Gateway, NAT Gateway, and appropriate route tables

## Deployment Steps

### Using AWS Management Console

1. Log in to the AWS Management Console
2. Navigate to CloudFormation service
3. Click "Create stack" > "With new resources (standard)"
4. Upload the `wordpress-ecs-stack.yaml` template
5. Fill in the required parameters:
   - `VpcId`: ID of your existing VPC
   - `VpcCIDR`: CIDR block of your VPC (e.g., 10.0.0.0/16)
   - `PublicSubnet1`: Public subnet ID in AZ-1
   - `PublicSubnet2`: Public subnet ID in AZ-2
   - `PrivateSubnet1`: Private subnet ID in AZ-1
   - `DomainName`: Your registered domain name
   - `DatabaseName`, `DatabaseUser`, `DatabasePassword`: MySQL credentials
   - `DatabaseInstanceType`, `EcsInstanceType`: Instance types based on your needs
6. Click "Next", add any tags if desired
7. Review the configuration and click "Create stack"

### Using AWS CLI

```bash
aws cloudformation create-stack \
  --stack-name WordPress-ECS-Stack \
  --template-body file://wordpress-ecs-stack.yaml \
  --parameters \
    ParameterKey=VpcId,ParameterValue=vpc-xxxxxxxx \
    ParameterKey=VpcCIDR,ParameterValue=10.0.0.0/16 \
    ParameterKey=PublicSubnet1,ParameterValue=subnet-xxxxxxxx \
    ParameterKey=PublicSubnet2,ParameterValue=subnet-yyyyyyyy \
    ParameterKey=PrivateSubnet1,ParameterValue=subnet-zzzzzzzz \
    ParameterKey=DomainName,ParameterValue=yourdomain.com \
    ParameterKey=DatabaseName,ParameterValue=wordpress \
    ParameterKey=DatabaseUser,ParameterValue=wordpress \
    ParameterKey=DatabasePassword,ParameterValue=your-secure-password \
    ParameterKey=DatabaseInstanceType,ParameterValue=db.t3.small \
    ParameterKey=EcsInstanceType,ParameterValue=t3.small \
  --capabilities CAPABILITY_IAM
```

## Post-Deployment Configuration

1. After the stack creation completes, retrieve the load balancer DNS name:
   ```bash
   aws cloudformation describe-stacks \
     --stack-name WordPress-ECS-Stack \
     --query "Stacks[0].Outputs[?OutputKey=='LoadBalancerDNS'].OutputValue" \
     --output text
   ```

2. Create a CNAME record in your domain's DNS settings pointing to the load balancer DNS name

3. Validate the ACM certificate (follow instructions sent to your email or in the AWS console)

4. Access your WordPress site at `https://yourdomain.com` and complete the setup

## Troubleshooting

- **ECS Service Not Starting**: Check ECS service events in the AWS console
- **Database Connection Issues**: Verify security group rules and database credentials
- **Certificate Validation**: Ensure DNS validation records are properly set up
- **File Permissions**: If WordPress cannot write to the filesystem, check EFS Access Point permissions

## Security Best Practices

1. Regularly update WordPress and plugins
2. Use strong database passwords
3. Implement AWS WAF for additional protection
4. Consider enabling AWS Shield for DDoS protection
5. Implement regular backups of EFS and RDS

## Scaling Considerations

- Increase ECS service's desired count to scale horizontally
- Consider using Auto Scaling for dynamic workloads
- For high traffic sites, consider upgrading RDS instance type or implementing read replicas