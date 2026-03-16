import os
import json
import boto3
from datetime import datetime as dt
from zoneinfo import ZoneInfo

def lambda_handler(event, context):
    # RDS操作用のBoto3クライアントを初期化
    rds_client = boto3.client('rds')

    # 環境変数から設定値を取得（Terraform側で設定された値）
    s3_bucket_name = os.environ.get('export_s3_bucket_name')
    env = os.environ.get('env', 'develop')
    db_name = os.environ.get('db_name', 'develop')
    
    # 日付処理（Lambdaの標準時間はUTCなので、明示的にJSTに変換して扱う）
    today = dt.today()
    jst_now = dt.now(ZoneInfo("Asia/Tokyo"))
    
    # EventBridgeから渡されるペイロードから、スナップショット名を取得
    snapshot_identifier = event['detail']['SourceIdentifier']
    print(f'snapshot:{snapshot_identifier}')

    # スナップショット名から元のDB識別子を抽出する（例: "mydb-cluster-snapshot-..." -> "mydb-cluster"）
    parts = snapshot_identifier.split("-")
    export_task_identifier = f"{parts[0]}-{parts[1]}"

    # エクスポートタスクの一意な名前を作成（同一の名前は設定できないため日付で切り分け）
    export_identifier = f"{export_task_identifier}-export-{jst_now.strftime('%Y%m%d')}"
    print(export_identifier)
    
    # S3の保存先プレフィックス（フォルダ階層）を定義: inbox/DB名/YYYYMMDD/
    s3_prefix = f"inbox/{db_name}/{jst_now.strftime('%Y%m%d')}"
    
    try:
        # 【抽出制御】エクスポートするスキーマ（データベース）を限定する
        # これにより、フルエクスポートによる無駄なコストと時間を削減
        export_only = [
            "sample_master",
            "sample_user"
        ]

        # RDSのスナップショットをS3へエクスポートするタスクを非同期で開始
        rds_client.start_export_task(
            ExportTaskIdentifier=export_identifier,
            SourceArn=event["detail"]['SourceArn'], # 対象のスナップショットARN
            S3BucketName=s3_bucket_name,            # 出力先のS3バケット
            IamRoleArn=os.environ.get('execution_iam_role_arn'), # RDSがS3に書き込むためのIAMロール
            KmsKeyId=os.environ.get('kms_key_id'),               # 暗号化に使用するKMSキー
            S3Prefix=s3_prefix,
            ExportOnly=export_only                  # 指定したスキーマのみ抽出
        )

        print(f"success: Snapshot {snapshot_identifier}")

        return {
            'statusCode': 200,
            'body': f"Snapshot {snapshot_identifier} successfully exported to S3."
        }

    except Exception as e:
        # エクスポートタスクの起動に失敗した場合のエラーハンドリング
        print(f"An error occurred: {str(e)}")
        return {
            'statusCode': 500,
            'body': f"Error: {str(e)}"
        }
