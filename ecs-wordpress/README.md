# WordPress on ECS with RDS and EFS

## Overview
This CloudFormation template deploys a highly available WordPress installation on AWS ECS. It is designed with security and scalability in mind, leveraging modern AWS services to provide a robust and manageable WordPress environment.

## Key Features
- **High Availability**: Deploys WordPress across multiple Availability Zones with an Application Load Balancer.
- **Secure by Design**:
  - All sensitive information, including database credentials and WordPress admin credentials, are stored in AWS Secrets Manager.
  - No secrets are exposed in the CloudFormation template or container environment variables.
  - IAM roles with least privilege access are used throughout the stack.
- **Persistent Storage**: Uses Amazon EFS for persistent storage of WordPress content, ensuring that your data is safe and highly available.
- **Managed Database**: Deploys an Amazon RDS MySQL instance for the WordPress database.
- **Customizable Configuration**:
  - Allows for custom PHP configurations via a `php.ini` file.
  - Nginx configuration can be customized as well.

## Deployment

### Prerequisites
- An existing VPC with public and private subnets.
- A registered domain name and a corresponding Hosted Zone ID in Route 53.
- The AWS CLI installed and configured with the necessary permissions.

### Deployment Steps
1.  **Clone the repository:**
    ```bash
    git clone <repository-url>
    cd <repository-name>
    ```
2.  **Create a Lambda layer for the `PyMySql` dependency:**
    ```bash
    ./create-lambda-layer.sh
    ```
    Take note of the `LayerVersionArn` from the output.
3.  **Deploy the CloudFormation stack:**
    ```bash
    ./deploy.sh \
      --stack-name my-wordpress-stack \
      --vpc-id vpc-0123456789abcdef0 \
      --pub-subnets subnet-0123456789abcdef0,subnet-fedcba9876543210f \
      --priv-subnets subnet-0abcdef1234567890,subnet-fedcba0987654321f \
      --domain-name your-domain.com \
      --hosted-zone-id Z0123456789ABCDEFGHIJ \
      --pymy-sql-layer-arn <layer-version-arn> \
      --wordpress-admin-secret-arn <admin-secret-arn>
    ```

## Configuration

### PHP Configuration
To customize the PHP configuration, edit the `wordpress/php.ini` file. The following settings are available by default:
```ini
; Custom PHP settings
; Example:
; upload_max_filesize = 100M
; post_max_size = 100M
```
The `docker-entrypoint.sh` script will copy this file to `/usr/local/etc/php/conf.d/custom.ini` in the WordPress container at startup.

### Nginx Configuration
The Nginx configuration can be modified by editing the `nginx/default.conf` file. This file is mounted into the Nginx container at `/etc/nginx/conf.d/default.conf`.

### Secrets Management
All secrets are managed through AWS Secrets Manager.
- **WordPress Database Credentials**: A secret named `<stack-name>/wordpress-db-credentials` is created to store the database host, name, username, and password.
- **WordPress Admin Credentials**: The ARN of a secret containing the WordPress admin username, password, and email must be provided during deployment. The secret should have the following structure:
  ```json
  {
    "username": "your-admin-user",
    "password": "your-admin-password",
    "email": "your-email@example.com"
  }
  ```

## Troubleshooting
- **Deployment Issues**: Check the CloudFormation stack events in the AWS console for any error messages.
- **WordPress Installation**: If the WordPress installation fails, check the logs for the `wordpress` container in CloudWatch.
- **PHP Configuration**: To verify that your custom PHP settings have been applied, you can use a `phpinfo()` page or run `php -i` inside the container.
