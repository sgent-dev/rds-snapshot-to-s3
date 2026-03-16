variable "aws_region" {
  description = "AWSのリージョン"
  type        = string
  default     = "ap-northeast-1"
}

variable "env" {
  description = "環境名（develop, stg, prdなど）"
  type        = string
  default     = "develop"
}

variable "db_name" {
  description = "対象のデータベース名（S3のプレフィックスに使用）"
  type        = string
  default     = "develop"
}