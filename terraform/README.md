# Terraform - S3 bucket for off-site backups (Part C)

Creates one private bucket: Block Public Access, SSE-S3 encryption, versioning,
30-day lifecycle, tags. No credentials are stored here.

    cp terraform.tfvars.example terraform.tfvars   # edit values
    terraform init
    terraform plan
    terraform apply

`terraform.tfstate` and `terraform.tfvars` are git-ignored (state can contain sensitive data).
`iam-policy.example.json` shows the least-privilege permissions the backup job needs
(list the bucket, put/get objects under `app01/`). Replace `BUCKET_NAME` first.
Learner Lab note: IAM users/roles may be blocked; see ../docs/aws-design.md.

## Evidence and limitation
`terraform init` and `terraform validate` passed; `terraform apply` created the bucket and then failed on a read
(`s3:GetBucketObjectLockConfiguration`) that a Learner Lab service control policy explicitly denies. We did not bypass it.
The same settings were applied with `scripts/create-s3-bucket.sh` and verified. See `../evidence/logs/terraform-s3.txt`.
A saved `terraform plan` output can be produced in CloudShell while the lab is running and added to `evidence/logs/`.
