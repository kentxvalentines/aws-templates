#/bin/bash

aws ec2 describe-instances \
  --region $1 \
  --filters "Name=instance-state-name,Values=running,pending" \
  --query "Reservations[].Instances[].{InstanceId: InstanceId, Name: Tags[?Key=='Name'].Value | [0], InstanceType: InstanceType, NetworkInterfaces: NetworkInterfaces[].{InterfaceId: NetworkInterfaceId, VpcId: VpcId, SubnetId: SubnetId, PrivateIps: PrivateIpAddresses[].PrivateIpAddress, PublicIp: Association.PublicIp, ElasticIpAllocationId: Association.AllocationId, SecurityGroups: Groups[].GroupName}}" \
  --output json | \
jq -r '
  # Define the header row
  ["InstanceId", "Name", "Type", "InterfaceId", "PrivateIps", "PublicIp", "IsElasticIp", "VpcId", "SubnetId", "SecurityGroups"],
  # Process the data
  (
    .[] as $instance | $instance.NetworkInterfaces[] as $iface |
    [
      $instance.InstanceId,
      $instance.Name,
      $instance.InstanceType,
      $iface.InterfaceId,
      ($iface.PrivateIps | join(";")),
      $iface.PublicIp,
      ($iface.ElasticIpAllocationId != null),
      $iface.VpcId,
      $iface.SubnetId,
      ($iface.SecurityGroups | join(";"))
    ]
  )
  | @csv
' > ec2_report.csv

echo "CSV report generated: ec2_report.csv"