variable "region" {
  type    = string
  default = "eu-north-1"
}

variable "state_bucket_name" {
  type = string

  validation {
    condition     = length(var.state_bucket_name) >= 3 && length(var.state_bucket_name) <= 63
    error_message = "The state bucket name must be a globally unique S3 bucket name from 3 to 63 characters."
  }
}
