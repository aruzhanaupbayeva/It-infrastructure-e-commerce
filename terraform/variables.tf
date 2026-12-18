variable "aws_region" {
  type        = string
  description = "AWS region (Learner Lab uses us-east-1)"
  default     = "us-east-1"
}

variable "team_id" {
  type        = string
  description = "Team number, for example 01"
}

variable "bucket_suffix" {
  type        = string
  description = "Random digits so the bucket name is globally unique, for example 4821"
}

variable "retention_days" {
  type        = number
  description = "Days after which backup objects and old versions are deleted"
  default     = 30
}
