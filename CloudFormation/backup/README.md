# AWS Backup Configuration via CloudFormation

This CloudFormation template automates the setup of AWS Backup for EC2 instances. It creates a backup plan that performs daily backups of instances tagged with specific key-value pairs and retains them for 35 days.

## Features

*   **Automated Daily Backups**: Configures daily backups for EC2 instances based on tags.
*   **Customizable Tagging**: Allows you to specify the tag key and value to identify instances for backup.
*   **Configurable Backup Vault**: Creates a dedicated backup vault with a customizable name.
*   **Flexible Schedule**: Defines a backup schedule using a cron expression.
*   **Retention Policy**: Sets a 35-day retention period for backups.
*   **IAM Role**: Creates an IAM role with necessary permissions for AWS Backup.

## Parameters

The template includes the following customizable parameters:

*   **`BackupTagKey`**:
    *   Description: The tag key used to identify EC2 instances for backup.
    *   Default: `Backup`
*   **`BackupTagValue`**:
    *   Description: The tag value used to identify EC2 instances for backup.
    *   Default: `true`
*   **`BackupVaultName`**:
    *   Description: Name for the backup vault.
    *   Default: `EC2-Daily-Backup-Vault`
*   **`BackupScheduleExpression`**:
    *   Description: Cron expression for the backup schedule (e.g., `"cron(0 5 ? * * *)"` for daily at 5 AM UTC).
    *   Default: `cron(0 5 ? * * *)`

## Resources Created

The following AWS resources are created by this template:

*   **`BackupRole`**: An IAM role that AWS Backup assumes to perform backup operations. It includes the `AWSBackupServiceRolePolicyForBackup` managed policy.
*   **`BackupVault`**: An AWS Backup vault where the backups will be stored.
*   **`BackupPlan`**: An AWS Backup plan named `EC2-Daily-Backup-Plan` with a rule `Daily-EC2-Backups`. This rule specifies the target backup vault, schedule, start/completion windows, and a 35-day lifecycle retention.
*   **`BackupSelection`**: Defines which resources are included in the backup plan. It selects EC2 instances based on the key name `Backup` and value equals to `true` parameters.

## Outputs

The template provides the following outputs:

*   **`BackupPlanId`**: The ID of the created backup plan.
*   **`BackupVaultName`**: The name of the backup vault.
*   **`BackupTagName`**: The tag key used for backup selection.
*   **`BackupTagValue`**: The tag value used for backup selection.

## Usage

1.  **Save the template**: Save the provided CloudFormation template (e.g., `AwsBackup.yml`).
2.  **Deploy via AWS CloudFormation**:
    *   Navigate to the AWS CloudFormation console.
    *   Click "Create stack" and choose "With new resources (standard)".
    *   Upload the `AwsBackup.yml` file.
    *   Provide a stack name and review the parameters. Adjust `BackupTagKey`, `BackupTagValue`, `BackupVaultName`, and `BackupScheduleExpression` as needed.
    *   Acknowledge that AWS CloudFormation might create IAM resources.
    *   Create the stack.
3.  **Tag your EC2 instances**: Ensure your EC2 instances that you want to back up are tagged with the specified `BackupTagKey` and `BackupTagValue` (e.g., `Backup:true`).

This will automatically configure daily backups for your tagged EC2 instances.
