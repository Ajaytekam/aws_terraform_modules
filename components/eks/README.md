# AWS EKS Cluster Terraform Module (`components/eks`)

Creates an AWS EKS cluster and a default managed EC2 node group, along with the required IAM roles and AWS managed policy attachments for the cluster control plane and worker nodes.

---

## Features

- **EKS Control Plane**: Provisions an `aws_eks_cluster` with configurable `kubernetes_version` and VPC `subnet_ids`.
- **Cluster IAM Role**: Creates `<cluster_name>-cluster-role` for `eks.amazonaws.com` and attaches `AmazonEKSClusterPolicy`.
- **Managed Node Group**: Provisions an `aws_eks_node_group` named `<cluster_name>-default-nodes` with configurable `instance_types` and auto-scaling bounds (`min_size`, `desired_size`, `max_size`).
- **Worker Node IAM Role**: Creates `<cluster_name>-node-role` for `ec2.amazonaws.com` and attaches `AmazonEKSWorkerNodePolicy`, `AmazonEKS_CNI_Policy`, and `AmazonEC2ContainerRegistryReadOnly`.

---

## Usage Examples

### 1. Minimal EKS Cluster with Defaults

```hcl
module "eks" {
  source       = "github.com/Ajaytekam/aws_terraform_modules//components/eks?ref=main"
  cluster_name = "dev-eks-cluster"
  subnet_ids   = ["subnet-0123456789abcdef0", "subnet-0fedcba9876543210"]
}
```

### 2. Custom Kubernetes Version, Instance Types, and Scaling

```hcl
module "eks_prod" {
  source             = "github.com/Ajaytekam/aws_terraform_modules//components/eks?ref=main"
  cluster_name       = "prod-eks-cluster"
  kubernetes_version = "1.30"
  subnet_ids         = ["subnet-0123456789abcdef0", "subnet-0fedcba9876543210"]
  instance_types     = ["t3.large", "t3a.large"]
  min_size           = 2
  desired_size       = 3
  max_size           = 6
}
```

---

## Requirements

| Name | Version |
| :--- | :--- |
| terraform | >= 1.5.0 |
| aws | >= 5.0 |

---

## Inputs

| Name | Description | Type | Default | Required |
| :--- | :--- | :--- | :--- | :---: |
| `cluster_name` | Name of the EKS cluster | `string` | n/a | yes |
| `kubernetes_version` | Kubernetes version to deploy on the EKS cluster | `string` | `"1.29"` | no |
| `subnet_ids` | List of VPC subnet IDs for the EKS cluster and managed node group | `list(string)` | n/a | yes |
| `instance_types` | List of EC2 instance types for the managed node group | `list(string)` | `["t3.medium"]` | no |
| `desired_size` | Desired number of worker nodes in the managed node group | `number` | `2` | no |
| `min_size` | Minimum number of worker nodes in the managed node group | `number` | `1` | no |
| `max_size` | Maximum number of worker nodes in the managed node group | `number` | `4` | no |

---

## Outputs

| Name | Description |
| :--- | :--- |
| `cluster_endpoint` | Endpoint URL for the EKS Kubernetes API server |
| `cluster_name` | Name of the created EKS cluster |
