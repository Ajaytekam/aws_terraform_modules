# Run SSM Command (`ssm-run`)

A GitHub Actions composite action that executes shell commands on an AWS EC2 instance via **AWS Systems Manager (`AWS-RunShellScript`)**, waits for completion, prints `STDOUT` / `STDERR`, and fails the step with GitHub Actions error annotations if the command does not succeed.

---

## Features

- Safely formats multi-line shell commands into JSON using `jq` (avoids bash/YAML quoting issues).
- Waits for SSM command completion before fetching results.
- Prints full `Status`, `ResponseCode` (exit code), `STDOUT`, and `STDERR` to the workflow logs.
- Emits `::error::` annotations and exits with code `1` if `Status` is not `Success`.
- Outputs `command-id` and `status` for downstream steps.

---

## Prerequisites

1. **Checkout the repository** (`actions/checkout@v4`) in the job before calling this local action.
2. **Configure AWS credentials** in the job (e.g., via `aws-actions/configure-aws-credentials@v4` with OIDC) prior to running this action.
3. **Target EC2 instance** must have the **SSM Agent** running and an IAM instance profile with SSM permissions (`AmazonSSMManagedInstanceCore`) showing `Online` in Fleet Manager.
4. **Runner tools:** `aws` CLI and `jq` must be available on the runner (pre-installed on GitHub-hosted `ubuntu-latest` runners).

---

## Required IAM Permissions

The IAM role/user assumed by GitHub Actions needs the following permissions:

```json
{
  "Version": "2012-10-17",
  "Statement": [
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

---

## Inputs

| Input | Description | Required | Default |
|---|---|---|---|
| `instance-id` | Target EC2 Instance ID (e.g., `i-0abc123def456`). | **Yes** | — |
| `commands` | Shell commands to run on the instance (one per line). Empty lines are ignored. | **Yes** | — |
| `timeout-seconds` | SSM execution timeout in seconds. | No | `"600"` |

---

## Outputs

| Output | Description |
|---|---|
| `command-id` | The AWS SSM Command ID generated for the execution. |
| `status` | Final SSM execution status (e.g., `Success`, `Failed`, `TimedOut`, `Cancelled`). |

---

## Usage

### Basic Example (with AWS OIDC)

```yaml
name: Deploy via SSM

on:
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

      - name: Deploy application on EC2
        uses: ./.github/actions/ssm-run
        with:
          instance-id: ${{ vars.EC2_INSTANCE_ID }}
          timeout-seconds: "300"
          commands: |
            set -e
            cd /home/ec2-user/app
            docker compose pull
            docker compose up -d --remove-orphans
            docker compose ps
```

### Reading Action Outputs

```yaml
      - name: Run health check
        id: healthcheck
        uses: ./.github/actions/ssm-run
        with:
          instance-id: ${{ vars.EC2_INSTANCE_ID }}
          commands: |
            curl -sf http://localhost/health

      - name: Print command metadata
        if: always()
        run: |
          echo "Command ID: ${{ steps.healthcheck.outputs.command-id }}"
          echo "Status: ${{ steps.healthcheck.outputs.status }}"
```

### Type Commands directly as input in Github Action

Since GitHub's `type: string` input is a single-line text box, you can chain multiple commands with `&&` or `;`.

```yaml  
name: Run Ad-Hoc SSM Command

on:
  workflow_dispatch:
    inputs:
      command:
        description: "Shell command to run on EC2"
        required: true
        type: string
        default: "uptime && docker ps"

permissions:
  id-token: write
  contents: read

jobs:
  run-on-ec2:
    runs-on: ubuntu-latest
    environment: production   # Recommended: restrict who can run arbitrary commands
    steps:
      - uses: actions/checkout@v4

      - name: Configure AWS credentials via OIDC
        uses: aws-actions/configure-aws-credentials@v4
        with:
          role-to-assume: ${{ secrets.AWS_ROLE_ARN }}
          aws-region: ${{ vars.AWS_REGION }}

      - name: Run input command via SSM
        uses: ./.github/actions/ssm-run
        with:
          instance-id: ${{ vars.EC2_INSTANCE_ID }}
          commands: ${{ inputs.command }}
```

### Pick from a Dropdown of Commands  

Safer than free-text input — users select from a predefined list. 

```yaml  
on:
  workflow_dispatch:
    inputs:
      command:
        description: "Select command to run on EC2"
        required: true
        type: choice
        options:
          - "docker compose -f /home/ec2-user/app/docker-compose.yml ps"
          - "docker compose -f /home/ec2-user/app/docker-compose.yml restart"
          - "docker compose -f /home/ec2-user/app/docker-compose.yml logs --tail=50"
          - "df -h && free -m"

jobs:
  run-on-ec2:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4

      - uses: aws-actions/configure-aws-credentials@v4
        with:
          role-to-assume: ${{ secrets.AWS_ROLE_ARN }}
          aws-region: ${{ vars.AWS_REGION }}

      - name: Execute selected command
        uses: ./.github/actions/ssm-run
        with:
          instance-id: ${{ vars.EC2_INSTANCE_ID }}
          commands: ${{ inputs.command }}
```  

### Friendly Choice Name → Multi-Line Commands  

If you want short names in the dropdown (`status`, `restart`, `cleanup`) instead of long raw commands. 

```yaml  
on:
  workflow_dispatch:
    inputs:
      action:
        description: "Action to run"
        required: true
        type: choice
        options:
          - status
          - restart
          - cleanup

jobs:
  run-on-ec2:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4

      - uses: aws-actions/configure-aws-credentials@v4
        with:
          role-to-assume: ${{ secrets.AWS_ROLE_ARN }}
          aws-region: ${{ vars.AWS_REGION }}

      - name: Check container status
        if: inputs.action == 'status'
        uses: ./.github/actions/ssm-run
        with:
          instance-id: ${{ vars.EC2_INSTANCE_ID }}
          commands: |
            cd /home/ec2-user/app
            docker compose ps

      - name: Restart app
        if: inputs.action == 'restart'
        uses: ./.github/actions/ssm-run
        with:
          instance-id: ${{ vars.EC2_INSTANCE_ID }}
          commands: |
            set -e
            cd /home/ec2-user/app
            docker compose restart
            docker compose ps

      - name: Prune unused Docker resources
        if: inputs.action == 'cleanup'
        uses: ./.github/actions/ssm-run
        with:
          instance-id: ${{ vars.EC2_INSTANCE_ID }}
          commands: |
            docker image prune -f
            df -h
```   

---

## Notes

- **Fail fast inside commands:** Include `set -e` as the first line of `commands` if you want the SSM script to stop immediately when any line fails; otherwise bash continues to subsequent lines and reports the exit code of the last command.
- **Working directory & user:** `AWS-RunShellScript` executes as `root` in a default SSM working directory, so always use `cd /absolute/path` or full file paths.
- **Line splitting:** Each non-empty line in `commands` is passed as an entry in the SSM `commands` array. Avoid splitting single shell statements across multiple lines without `\` or writing them on one line.
- **Sensitive values:** Avoid passing raw secrets directly in `commands`, as SSM `SendCommand` parameters are recorded in AWS SSM Command History.
