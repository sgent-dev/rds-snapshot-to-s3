# ---------------------------------------------
# S3バケット（エクスポート先）
# ---------------------------------------------
resource "aws_s3_bucket" "rds_export_bucket" {
  bucket = "sgent-rds-export-bucket-${var.env}"
}

# ---------------------------------------------
# Lambda関数（Pythonコードのデプロイ）
# ---------------------------------------------
resource "aws_lambda_function" "rds_export_lambda" {
  # 事前に src/ ディレクトリのPythonコードをzip化しておく前提
  filename      = "../src/lambda_function.zip" 
  function_name = "TriggerRdsSnapshotExport-${var.env}"
  role          = aws_iam_role.lambda_exec_role.arn
  handler       = "lambda_function.lambda_handler"
  runtime       = "python3.12" # 最新の推奨ランタイム
  timeout       = 30

  # Pythonコードに渡す環境変数
  environment {
    variables = {
      export_s3_bucket_name  = aws_s3_bucket.rds_export_bucket.bucket
      env                    = var.env
      db_name                = var.db_name
      execution_iam_role_arn = aws_iam_role.rds_export_role.arn
      kms_key_id             = aws_kms_key.rds_export_key.arn
    }
  }
}

# ---------------------------------------------
# EventBridge（自動バックアップ完了時にLambdaを起動）
# ---------------------------------------------
resource "aws_cloudwatch_event_rule" "rds_snapshot_event" {
  name        = "rds-automated-snapshot-creation-${var.env}"
  description = "Trigger Lambda on RDS automated snapshot creation"
  
  event_pattern = jsonencode({
    source      = ["aws.rds"]
    detail-type = ["RDS DB Snapshot Event"]
    detail = {
      EventCategories = ["creation"]
      SourceType      = ["SNAPSHOT"]
    }
  })
}

resource "aws_cloudwatch_event_target" "trigger_lambda" {
  rule      = aws_cloudwatch_event_rule.rds_snapshot_event.name
  target_id = "SendToLambda"
  arn       = aws_lambda_function.rds_export_lambda.arn
}

resource "aws_lambda_permission" "allow_eventbridge" {
  statement_id  = "AllowExecutionFromEventBridge"
  action        = "lambda:InvokeFunction"
  function_name = aws_lambda_function.rds_export_lambda.function_name
  principal     = "events.amazonaws.com"
  source_arn    = aws_cloudwatch_event_rule.rds_snapshot_event.arn
}