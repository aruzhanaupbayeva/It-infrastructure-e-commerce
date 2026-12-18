#!/usr/bin/env bash
# Creates and hardens the backup bucket with the AWS CLI (same settings as terraform/s3.tf).
# Used because the Learner Lab policy denies s3:GetBucketObjectLockConfiguration,
# which the Terraform AWS provider reads after creating a bucket.
set -Eeuo pipefail
B=${1:?usage: create-s3-bucket.sh <bucket-name>}
R=us-east-1
aws s3api head-bucket --bucket "$B" 2>/dev/null || aws s3api create-bucket --bucket "$B" --region "$R"
aws s3api put-public-access-block --bucket "$B" --public-access-block-configuration BlockPublicAcls=true,IgnorePublicAcls=true,BlockPublicPolicy=true,RestrictPublicBuckets=true
aws s3api put-bucket-encryption --bucket "$B" --server-side-encryption-configuration '{"Rules":[{"ApplyServerSideEncryptionByDefault":{"SSEAlgorithm":"AES256"}}]}'
aws s3api put-bucket-versioning --bucket "$B" --versioning-configuration Status=Enabled
aws s3api put-bucket-lifecycle-configuration --bucket "$B" --lifecycle-configuration '{"Rules":[{"ID":"expire-old-backups","Status":"Enabled","Filter":{},"Expiration":{"Days":30},"NoncurrentVersionExpiration":{"NoncurrentDays":30},"AbortIncompleteMultipartUpload":{"DaysAfterInitiation":7}}]}'
aws s3api put-bucket-tagging --bucket "$B" --tagging 'TagSet=[{Key=Project,Value=TinyShop},{Key=Team,Value=01},{Key=Owner,Value=StudentC},{Key=Purpose,Value=database-backups}]'
echo "--- verify"
aws s3api get-public-access-block --bucket "$B" --query 'PublicAccessBlockConfiguration' --output text
aws s3api get-bucket-encryption --bucket "$B" --query 'ServerSideEncryptionConfiguration.Rules[0].ApplyServerSideEncryptionByDefault.SSEAlgorithm' --output text
aws s3api get-bucket-versioning --bucket "$B" --query Status --output text
aws s3api get-bucket-lifecycle-configuration --bucket "$B" --query 'Rules[0].[ID,Expiration.Days]' --output text
aws s3api get-bucket-tagging --bucket "$B" --query 'TagSet[].[Key,Value]' --output text
