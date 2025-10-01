# CloudFormation IAM Role

This project provides a CloudFormation template to deploy an IAM role with the necessary permissions for AWS Systems Manager (SSM) and CloudWatch.

## Purpose

The purpose of this project is to simplify the deployment of IAM roles that allow EC2 instances to communicate with AWS Systems Manager and CloudWatch for monitoring and management.

## Usage

### Option 1: AWS Management Console Deployment

1. Sign in to the AWS Management Console
2. Navigate to the CloudFormation console at https://console.aws.amazon.com/cloudformation
3. Click "Create stack" and select "With new resources (standard)"
4. Under "Specify template", select "Upload a template file"
5. Click "Choose file" and upload the `templates/ec2-ssm-role.yaml` file
6. Click "Next"
7. Enter a Stack name (e.g., "ec2-ssm-role-stack")
8. Click "Next" on the "Configure stack options" page
9. Review the configuration and check the acknowledgment box for IAM resources
10. Click "Create stack"

### Option 2: AWS CLI Deployment

1. **Clone the repository**:
   ```
   git clone <repository-url>
   cd cloudformation-iam-role
   ```

2. **Deploy the CloudFormation stack**:
   Use the AWS CLI to deploy the CloudFormation template:
   ```
   aws cloudformation create-stack --stack-name <stack-name> --template-body file://templates/ec2-ssm-role.yaml --capabilities CAPABILITY_NAMED_IAM
   ```

3. **Review the policies**:
   The policies required for the IAM role are located in the `policies` directory. Review `ssm-policy.json` and `cloudwatch-policy.json` for the specific permissions granted.

4. **Cleanup**:
   To delete the stack and associated resources, run:
   ```
   aws cloudformation delete-stack --stack-name <stack-name>
   ``` 

This README provides an overview of the project and instructions for deployment and management of the IAM role using CloudFormation.