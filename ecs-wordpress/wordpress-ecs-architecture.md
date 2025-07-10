# WordPress on AWS ECS Architecture

Below is a detailed architecture diagram of the WordPress deployment on AWS ECS:

## Key Components

1. **Application Load Balancer (ALB)**
   - Deployed across two Availability Zones (AZ-1 and AZ-2)
   - Listens on port 443 (HTTPS)
   - Automatic HTTP to HTTPS redirect
   - Associated with ACM certificate for SSL/TLS

2. **ECS Cluster and Service (in AZ-1)**
   - Fargate launch type for serverless container management
   - Security group that only allows traffic from VPC CIDR

3. **ECS Task Definition with Two Containers**
   - **WordPress Container (wordpress:php8.2-fpm-alpine)**
     - Processes PHP code
     - Connected to RDS for database operations
     - Volume mount to EFS Access Point at /var/www/html
   
   - **Nginx Container**
     - Acts as a reverse proxy to WordPress container
     - Configured with caching for static files
     - Exposes port 80 for the target group

4. **EFS and EFS Access Point (in AZ-1)**
   - Provides persistent storage for WordPress files
   - Access Point configured for WordPress container permissions

5. **RDS MySQL Single Instance (in AZ-1)**
   - Database for WordPress
   - Security group allows connections only from ECS tasks

6. **ACM Certificate**
   - SSL/TLS certificate for the specified domain
   - Used by the ALB for HTTPS termination

## Security Aspects

- ALB security group allows HTTP (80) and HTTPS (443) from the internet
- ECS security group only allows traffic from VPC CIDR
- RDS and EFS security groups only allow traffic from ECS security group
- All traffic within the VPC is encrypted

## High Availability

- ALB spans two Availability Zones for high availability
- WordPress data is persisted on EFS, allowing for container replacement
- Service can be scaled horizontally by increasing the desired task count

## Traffic Flow

1. Users connect to the ALB via HTTPS (port 443)
2. ALB forwards traffic to the target group (port 80)
3. Target group routes traffic to the Nginx container
4. Nginx serves static content from cache or forwards PHP requests to WordPress container
5. WordPress container processes PHP and interacts with the database and filesystem