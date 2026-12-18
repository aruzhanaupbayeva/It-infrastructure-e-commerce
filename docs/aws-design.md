# AWS design (Part C)

Goal: a third, off-site copy of the database backups (copies: app01, ops01, S3).

| Item | Value |
|------|-------|
| Bucket | `tinyshop-team01-backups-5207` (us-east-1), created 2026-12-15 |
| Public access | Block Public Access: all four settings on (verified) |
| Encryption | SSE-S3 (AES256) (verified) |
| Versioning | Enabled (verified) |
| Lifecycle | delete objects and old versions after 30 days (verified) |
| Tags | Project=TinyShop, Team=01, Owner=StudentC, Purpose=database-backups |
| Prefix used by the backup job | `app01/` |
| Least-privilege policy | `terraform/iam-policy.example.json` (list bucket, put/get under `app01/`) |

## What was tested (T33)
Upload, list and download of a test object; sha256 before and after identical; object stored encrypted.
Nightly `shop-backup` on app01 copies the dump and checksum to `s3://<bucket>/app01/` when keys are present.

## Learner Lab limits (documented honestly, not bypassed)
1. `terraform apply` created the bucket but then failed on a read the AWS provider does: the lab's service control policy
   denies `s3:GetBucketObjectLockConfiguration` (AccessDenied, explicit deny in a service control policy).
   The same settings were therefore applied with the AWS CLI script `scripts/create-s3-bucket.sh`.
   `terraform validate` passes and `terraform/` stays as the infrastructure-as-code description.
2. Learner Lab keys are temporary (session of a few hours). They are placed by hand in `/root/.aws/credentials` (mode 0600) on app01
   and are never stored in Git, Ansible, chat or documents. After a disaster-recovery rebuild they must be placed again.
3. Creating IAM users/roles is not possible in the lab, so the temporary lab role is used; the least-privilege policy is documented as the target.
