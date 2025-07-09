import boto3
import os
import json
import logging
from datetime import datetime
from zoneinfo import ZoneInfo
from botocore.exceptions import ClientError

logger = logging.getLogger()
logger.setLevel(logging.INFO)

def extract_hour_from_tag(tag_value, default):
    """Extract hour from tag value or return default"""
    if not tag_value:
        return default

    # Handle format like "schedulestart:8"
    if ':' in tag_value:
        value = tag_value.split(':')[1].strip()
        if value.isdigit():
            return int(value)
    # Handle simple numeric value
    elif tag_value.isdigit():
        return int(tag_value)

    return default

def handler(event, context):
    logger.info("Starting ECS service scheduler function")
    
    # Get current hour in the specified timezone (using zoneinfo)
    timezone = ZoneInfo(os.environ.get('TIMEZONE', 'Asia/Kuala_Lumpur'))
    current_time = datetime.now(timezone)
    current_hour = current_time.hour

    logger.info(f"Current time: {current_time}, hour: {current_hour} in {timezone}")

    # For testing: Override current hour if specified in the event
    if 'current_hour' in event:
        current_hour = int(event['current_hour'])
        logger.info(f"Overriding current hour to: {current_hour} for testing")

    dynamodb = boto3.resource('dynamodb')
    table = dynamodb.Table(os.environ['DYNAMODB_TABLE'])
    ecs = boto3.client('ecs')
    
    # List all ECS clusters
    clusters = ecs.list_clusters()['clusterArns']
    services_processed = 0
    
    for cluster_arn in clusters:
        # List services in batches (ECS API limits)
        next_token = None
        while True:
            list_args = {'cluster': cluster_arn, 'maxResults': 100}
            if next_token:
                list_args['nextToken'] = next_token
            
            services_response = ecs.list_services(**list_args)
            services = services_response.get('serviceArns', [])
            next_token = services_response.get('nextToken')
            if not services:
                break
            
            # Process services in batches (max 10 per describe_services call)
            for i in range(0, len(services), 10):
                service_batch = services[i:i+10]
                service_details = ecs.describe_services(cluster=cluster_arn, services=service_batch)

                for service in service_details['services']:
                    service_arn = service['serviceArn']
                    service_name = service['serviceName']

                    # Get tags for the service
                    tags_response = ecs.list_tags_for_resource(resourceArn=service_arn)
                    tags = {tag['key']: tag['value'] for tag in tags_response.get('tags', [])}
                    
                    # Check for schedulestart tag
                    if 'schedulestart' in tags:
                        start_hour = extract_hour_from_tag(tags.get('schedulestart'), 8)  # Default 8 AM

                        if current_hour == start_hour:
                            try:
                                response = table.get_item(Key={'ServiceArn': service_arn})
                                if 'Item' in response:
                                    # Convert Decimal to int for ECS API compatibility
                                    desired_count = int(response['Item']['DesiredCount'])
                                    current_count = service['desiredCount']
                                    
                                    # Only start if not already running
                                    if current_count == 0:
                                        logger.info(f"Starting service {service_name} in cluster {cluster_arn} with desired count {desired_count}")
                                        
                                        # Start the service by setting desired count to saved value
                                        ecs.update_service(
                                            cluster=cluster_arn,
                                            service=service_name,
                                            desiredCount=desired_count
                                        )
                                        
                                        logger.info(f"Service {service_name} started with desired count {desired_count}")
                                    else:
                                        logger.info(f"Service {service_name} already running with count {current_count}, not changing")
                                else:
                                    logger.warning(f"No saved desired count found for service {service_name}")
                            except ClientError as e:
                                logger.error(f"Error retrieving saved desired count: {e}")
                        else:
                            logger.info(f"Service {service_name} has start hour {start_hour}, current hour is {current_hour}, not starting")
            
                    # Check for schedulestop tag
                    if 'schedulestop' in tags:
                        stop_hour = extract_hour_from_tag(tags.get('schedulestop'), 18)  # Default 6 PM

                        if current_hour == stop_hour:
                            current_desired_count = service['desiredCount']

                            # Only save and stop if there are running tasks
                            if current_desired_count > 0:
                                logger.info(f"Stopping service {service_name} in cluster {cluster_arn}")

                                # Save current desired count to DynamoDB
                                table.put_item(
                                    Item={
                                        'ServiceArn': service_arn,
                                        'DesiredCount': current_desired_count,
                                        'ClusterArn': cluster_arn,
                                        'ServiceName': service_name
                                    }
                                )

                                # Stop the service by setting desired count to 0
                                ecs.update_service(
                                    cluster=cluster_arn,
                                    service=service_name,
                                    desiredCount=0
                                )

                                logger.info(f"Service {service_name} stopped and desired count {current_desired_count} saved")
                            else:
                                logger.info(f"Service {service_name} already stopped (count: {current_desired_count})")
                        else:
                            logger.info(f"Service {service_name} has stop hour {stop_hour}, current hour is {current_hour}, not stopping")

                    services_processed += 1

            if not next_token:
                break

    return {
        'statusCode': 200,
        'body': json.dumps(f'ECS scheduler processed {services_processed} services at hour {current_hour}')
    }