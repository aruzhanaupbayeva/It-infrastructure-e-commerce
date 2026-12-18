output "bucket_name" {
  description = "Name of the backup bucket (put it into backup_s3_bucket in Ansible)"
  value       = aws_s3_bucket.backups.bucket
}

output "region" {
  value = var.aws_region
}
