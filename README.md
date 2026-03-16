# rds-snapshot-to-s3

AWS EventBridgeとLambdaを使用して、RDSの自動スナップショット作成をトリガーに、指定したスキーマ（データベース）のみをS3へ自動エクスポートするサーバーレスデータ連携基盤です。インフラはTerraformでコード化（IaC）されています。

## 💡 特徴 (Features)

- **コストと時間の削減**: フルエクスポートを行わず、`ExportOnly` を使用して必要なスキーマ（例: `prd_master`, `prd_user`）のみを抽出します。
- **クリーンなIaC構成**: 複雑になりがちなIAM（権限）とKMS（暗号化）の設定を `iam.tf` として分離し、可読性と保守性を高めています。

## 📁 ディレクトリ構成 (Directory Structure)

```text
.
├── terraform/               # インフラ構築（Terraform）
│   ├── main.tf              # コアリソース（S3, Lambda, EventBridge）
│   ├── iam.tf               # 権限・セキュリティ設定（IAM, KMS）
│   ├── variables.tf         # 環境変数定義
│   └── provider.tf          # AWSプロバイダー設定
└── src/                     # アプリケーション
    └── lambda_function.py   # スナップショットエクスポート処理（Python）
