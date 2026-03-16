# ---------------------------------------------
# KMSキー（RDSエクスポート時の暗号化に必須）
# ---------------------------------------------
resource "aws_kms_key" "rds_export_key" {
  description             = "KMS key for RDS snapshot export to S3"
  deletion_window_in_days = 7
}

# ---------------------------------------------
# RDS用IAMロール（RDSがS3に書き込み、KMSを使う権限）
# ---------------------------------------------
resource "aws_iam_role" "rds_export_role" {
  name = "rds-s3-export-role-${var.env}"
  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Action = "sts:AssumeRole"
      Effect = "Allow"
      Principal = { Service = "export.rds.amazonaws.com" }
    }]
  })
}

resource "aws_iam_role_policy" "rds_export_policy" {
  role = aws_iam_role.rds_export_role.id
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = ["s3:PutObject*", "s3:ListBucket", "s3:GetBucketLocation"]
        Resource = [
          aws_s3_bucket.rds_export_bucket.arn,
          "${aws_s3_bucket.rds_export_bucket.arn}/*"
        ]
      },
      {
        Effect = "Allow"
        Action = ["kms:Encrypt", "kms:Decrypt", "kms:ReEncrypt*", "kms:GenerateDataKey*", "kms:DescribeKey"]
        Resource = [aws_kms_key.rds_export_key.arn]
      }
    ]
  })
}

# ---------------------------------------------
# Lambda用IAMロール（LambdaがRDSエクスポートを実行する権限）
# ---------------------------------------------
resource "aws_iam_role" "lambda_exec_role" {
  name = "lambda-rds-export-exec-role-${var.env}"
  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Action = "sts:AssumeRole"
      Effect = "Allow"
      Principal = { Service = "lambda.amazonaws.com" }
    }]
  })
}

resource "aws_iam_role_policy" "lambda_policy" {
  role = aws_iam_role.lambda_exec_role.id
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect   = "Allow"
        Action   = ["rds:StartExportTask"]
        Resource = ["*"]
      },
      {
        Effect   = "Allow"
        Action   = ["iam:PassRole"]
        Resource = [aws_iam_role.rds_export_role.arn]
      },
      {
        Effect   = "Allow"
        Action   = ["logs:CreateLogGroup", "logs:CreateLogStream", "logs:PutLogEvents"]
        Resource = ["arn:aws:logs:*:*:*"]
      }
    ]
  })
}