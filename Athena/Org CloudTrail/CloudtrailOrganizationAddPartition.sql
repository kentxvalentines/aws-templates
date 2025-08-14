ALTER TABLE cloudtrail_logs ADD
PARTITION (account='976264164493',
region='us-east-1',
year='2025',
month='02',
day='*')
LOCATION 's3://aws-cloudtrail-logs-774412615956-d03eee15/AWSLogs/o-ncqo5pyvzu/976264164493/CloudTrail/us-east-1/2025/02/'