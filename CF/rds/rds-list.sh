#!/bin/bash

aws rds describe-db-instances \
  --region $1 \
  --output json | \
jq -r '
  # Define the header row
  [
    "DBIdentifier", "Status", "Role", "Engine", "Version", "InstanceClass", "MultiAZ",
    "StorageType", "StorageSizeGB", "Encrypted", "Endpoint", "Port",
    "VpcSecurityGroups", "DBSubnetGroup", "SourceDB"
  ],
  # Process the data from the "DBInstances" array
  (
    .DBInstances[] as $db |
    [
      $db.DBInstanceIdentifier,
      $db.DBInstanceStatus,
      (if $db.ReadReplicaSourceDBInstanceIdentifier then "ReadReplica" else "Primary/Standalone" end),
      $db.Engine,
      $db.EngineVersion,
      $db.DBInstanceClass,
      $db.MultiAZ,
      $db.StorageType,
      $db.AllocatedStorage,
      $db.StorageEncrypted,
      ($db.Endpoint.Address // "N/A"),
      ($db.Endpoint.Port // "N/A"),
      ($db.VpcSecurityGroups | map(.VpcSecurityGroupId) | join(";")),
      $db.DBSubnetGroup.DBSubnetGroupName,
      ($db.ReadReplicaSourceDBInstanceIdentifier // "")
    ]
  )
  | @csv
' > rds_report.csv

echo "RDS report generated: rds_report.csv"
