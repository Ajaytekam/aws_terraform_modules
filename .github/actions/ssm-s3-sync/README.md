# Sync Repo Code to EC2 via S3 & SSM (`ssm-s3-sync`)

A GitHub Actions composite action that packages repository code into a `.tar.gz` archive, uploads it to an Amazon S3 bucket, and downloads/extracts it onto an EC2 instance using **AWS Systems Manager (`AWS-RunShellScript`)**.

---

## Features

- Packages code from `source-dir` while excluding specified paths (defaults to `.git .github`).
- Uploads uniquely named archives (`<sha>-<run_id>-<run_attempt>.tar.gz`) to S3 to avoid collisions on re-runs.
- Uses `jq` with `@sh` escaping to safely construct SSM shell commands.
- Waits for SSM command execution, prints `Status`, `ResponseCode`, `STDOUT`, and `STDERR`, and fails with `::error::` annotations if `Status` is not `Success`.
- Outputs `s3-uri`, `command-id`, and `status` for downstream steps.

---

## Prerequisites

1. **Checkout the repository** (`actions/checkout@v4`) in the job before calling this local action.
2. **Configure AWS credentials** in the job (e.g., via `aws-actions/configure-aws-credentials@v4` with OIDC) prior to running this action.
3. **Target EC2 instance** must have:
   - **SSM Agent** running and showing `Online` in AWS Systems Manager.
   - **AWS CLI (`aws`)** and **`tar`** installed on the instance.
   - An **IAM Instance Profile** with `s3:GetObject` permission for the staging bucket.
4. **Runner tools:** `aws` CLI, `jq`, and `tar` must be available on the runner (pre-installed on GitHub-hosted `ubuntu-latest` runners).

---

## Required IAM Permissions

### 1. GitHub Actions OIDC Role (or IAM User)

```json
{
  "Version": "2012-10-17",
  "Statement": [
    {
      "Effect": "Allow",
      "Action": "s3:PutObject",
      "Resource": "arn:aws:s3:::<YOUR_BUCKET>/*"
    },
    {
      "Effect": "Allow",
      "Action": "ssm:SendCommand",
      "Resource": [
        "arn:aws:ssm:<REGION>::document/AWS-RunShellScript",
        "arn:aws:ec2:<REGION>:<ACCOUNT_ID>:instance/<INSTANCE_ID>"
      ]
    },
    {
      "Effect": "Allow",
      "Action": "ssm:GetCommandInvocation",
      "Resource": "*"
    }
  ]
}
```

### 2. EC2 Instance Profile Role

```json
{
  "Version": "2012-10-17",
  "Statement": [
    {
      "Effect": "Allow",
      "Action": "s3:GetObject",
      "Resource": "arn:aws:s3:::<YOUR_BUCKET>/*"
    }
  ]
}
```

---

## Inputs

| Input | Description | Required | Default |
|---|---|---|---|
| `instance-id` | Target EC2 Instance ID (e.g., `i-0abc123def456`). | **Yes** | — |
| `s3-bucket` | S3 bucket name used to stage the code archive. | **Yes** | — |
| `target-dir` | Destination directory on the EC2 instance. | **Yes** | — |
| `s3-prefix` | Key prefix inside the S3 bucket. | No | `"deployments"` |
| `source-dir` | Local directory in the runner to package. | No | `"."` |
| `exclude` | Space-separated paths/patterns passed to `tar --exclude`. | No | `".git .github"` |
| `timeout-seconds` | SSM execution timeout in seconds. | No | `"600"` |

---

## Outputs

| Output | Description |
|---|---|
| `s3-uri` | Full S3 URI of the uploaded archive (e.g., `s3://my-bucket/deployments/<sha>-<run_id>-<attempt>.tar.gz`). |
| `command-id` | The AWS SSM Command ID generated for the EC2 download/extract step. |
| `status` | Final SSM execution status (e.g., `Success`, `Failed`, `TimedOut`, `Cancelled`). |

---

## Usage

### Basic Deployment (Sync Code + Restart App)

```yaml
name: Deploy Code to EC2

on:
  push:
    branches: [main]
  workflow_dispatch:

permissions:
  id-token: write
  contents: read

jobs:
  deploy:
    runs-on: ubuntu-latest
    steps:
      - name: Checkout repository
        uses: actions/checkout@v4

      - name: Configure AWS credentials via OIDC
        uses: aws-actions/configure-aws-credentials@v4
        with:
          role-to-assume: ${{ secrets.AWS_ROLE_ARN }}
          aws-region: us-east-1

      - name: Sync code to EC2 via S3 & SSM
        id: sync
        uses: ./.github/actions/ssm-s3-sync
        with:
          instance-id: ${{ vars.EC2_INSTANCE_ID }}
          s3-bucket: ${{ vars.DEPLOY_S3_BUCKET }}
          target-dir: /home/ec2-user/app

      - name: Rebuild and restart containers
        uses: ./.github/actions/ssm-run
        with:
          instance-id: ${{ vars.EC2_INSTANCE_ID }}
          commands: |
            set -e
            cd /home/ec2-user/app
            docker compose up -d --build --remove-orphans
```

### Custom Subdirectory & Exclusions

```yaml
      - name: Sync built frontend assets only
        uses: ./.github/actions/ssm-s3-sync
        with:
          instance-id: ${{ vars.EC2_INSTANCE_ID }}
          s3-bucket: ${{ vars.DEPLOY_S3_BUCKET }}
          s3-prefix: frontend-releases
          source-dir: ./dist
          exclude: "*.map"
          target-dir: /var/www/html
          timeout-seconds: "300"
```

### Reading Outputs

```yaml
      - name: Print sync details
        if: always()
        run: |
          echo "Uploaded S3 URI : ${{ steps.sync.outputs.s3-uri }}"
          echo "SSM Command ID  : ${{ steps.sync.outputs.command-id }}"
          echo "SSM Status      : ${{ steps.sync.outputs.status }}"
```

---

## Notes

- **Non-destructive extraction:** Files are extracted into `target-dir` without deleting existing untracked files (such as `.env` files on the server). Existing files with matching paths are overwritten.
- **File ownership:** `AWS-RunShellScript` executes as `root`, so extracted files and newly created directories will be owned by `root` unless changed afterward (e.g., `chown -R ec2-user:ec2-user /home/ec2-user/app`).
- **S3 cleanup:** Because every run uploads a unique archive, consider adding an **S3 Lifecycle Rule** on your `s3-prefix` (e.g., expire objects after 7–30 days) to control storage costs.
