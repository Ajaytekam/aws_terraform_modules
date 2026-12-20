# AWS `fck-nat` NAT Instance Terraform Module (`components/fck_nat`)

Deploys an open-source **`fck-nat`** EC2 instance (Amazon Linux 2023) in a public subnet as a low-cost replacement for an AWS Managed NAT Gateway, complete with a dedicated Elastic Network Interface (`source_dest_check = false`), optional Elastic IP, scoped security group rules, optional SSM access, and automatic private route table configuration.

---

## Features

- **Official `fck-nat` AMI Discovery**:
  - Automatically fetches the latest `fck-nat-al2023-*` AMI from AWS owner `568608671756` for `arm64` (default `t4g.nano`) or `x86_64` (`t3.nano`), or uses a custom `ami_id`.
- **Dedicated ENI & Source/Destination Check Disabled**:
  - Creates an `aws_network_interface` in `public_subnet_id` with `source_dest_check = false` so AWS forwards private subnet traffic through the instance.
  - Automatically allocates and associates an Elastic IP (`allocate_eip = true`) or attaches an existing `eip_allocation_id`.
- **Private Subnet Security & Routing**:
  - Scopes the `fck-nat` security group ingress to `allowed_cidr_blocks`, the CIDRs of `private_subnet_id` / `private_subnet_ids`, or the VPC CIDR as fallback.
  - Adds a `0.0.0.0/0` route targeting the `fck-nat` ENI to `private_route_table_id` / `private_route_table_ids` (recommended when creating VPC + `fck-nat` together) or auto-discovers route tables for existing `private_subnet_id` / `private_subnet_ids`.
- **Optional SSM Management**:
  - Provisions an IAM role and instance profile with `AmazonSSMManagedInstanceCore` (`enable_ssm = true` by default) for SSH-less management.

---

## Architecture: Where `fck-nat` Sits & How It Differs from NAT Gateway

Both **AWS Managed NAT Gateway** and **`fck-nat`** sit inside a **Public Subnet** (because they require a direct route to the Internet Gateway), while serving outbound traffic for instances in **Private Subnets**.

### Traffic Flow Diagram

```text
+-------------------------------------------------------------------------------+
|                                 AWS VPC                                       |
|                                                                               |
|  +-------------------------------+      +----------------------------------+  |
|  |        Private Subnet         |      |          Public Subnet           |  |
|  |                               |      |                                  |  |
|  |  +-------------------------+  |      |  +----------------------------+  |  |
|  |  |  Private EC2 / ECS / DB |  |      |  |    fck-nat (t4g.nano)      |  |  |
|  |  |  (No Public IP)         |  |      |  |  - Security Group (VPC in) |  |  |
|  |  +------------+------------+  |      |  |  - ENI (src/dst check=off) |  |  |
|  |               |               |      |  |  - Elastic IP (EIP)        |  |  |
|  +---------------|---------------+      |  +-------------+--------------+  |  |
|                  |                      +----------------|-----------------+  |
|  Private Route Table:                                    |                    |
|  0.0.0.0/0 -> eni-xxxxxx (fck-nat)      Public Route Table:                   |
|                  |                      0.0.0.0/0 -> igw-xxxxxx               |
|                  +---------> (1) ------->----------------+-------> (2) -------+---> [ IGW ] ---> Internet
+-------------------------------------------------------------------------------+

  Compare with AWS Managed NAT Gateway:
  Private Route Table: 0.0.0.0/0 -> nat-xxxxxx (AWS-managed appliance in Public Subnet, no Security Group)
```

### `fck-nat` vs. AWS Managed NAT Gateway

| Dimension | AWS Managed NAT Gateway | `fck-nat` (`components/fck_nat`) |
| :--- | :--- | :--- |
| **Underlying Resource** | AWS-managed multi-host network appliance | EC2 instance (`t4g.nano` default) running Amazon Linux 2023 |
| **Deployment Location** | Public Subnet | Public Subnet (`public_subnet_id`) |
| **Private Route Target** | `nat_gateway_id` (`nat-...`) | `network_interface_id` (`eni-...`) |
| **Source / Dest Check** | Handled transparently by AWS | Explicitly disabled (`source_dest_check = false`) on ENI |
| **Firewall Controls** | Subnet NACLs only (no Security Groups) | EC2 Security Group + Subnet NACLs |
| **High Availability** | Built-in AZ redundancy; sub-second failover | Single instance in this module (or ASG + ENI in HA setups, ~30–60s recovery) |
| **Operational Overhead** | Zero (fully managed by AWS) | Low (you manage EC2 instance lifecycle / AMI updates via SSM) |

---

## Cost Comparison (Typical `us-east-1` Estimate)

| Cost Component | AWS Managed NAT Gateway | `fck-nat` (`t4g.nano`) |
| :--- | :--- | :--- |
| **Hourly / Monthly Fixed Cost** | ~$0.045/hr (**~$32.85/month**) per AZ | ~$0.0042/hr (**~$3.07/month**) on-demand |
| **NAT Data Processing Fee** | **$0.045 / GB** processed | **$0.00 / GB** |
| **Elastic IP (when attached)** | $0.005/hr (~$3.65/month) | $0.005/hr (~$3.65/month) |
| **Example: 500 GB/month traffic** | ~$32.85 + $22.50 + $3.65 = **~$59.00/mo** | ~$3.07 + $0.00 + $3.65 = **~$6.72/mo** |

> [!NOTE]
> Standard AWS **Internet Data Transfer Out** charges and **cross-AZ data transfer** charges ($0.01/GB each direction if your private subnet and `fck-nat` public subnet are in different Availability Zones) apply equally to both options.

---

## Bottlenecks & Limitations

1. **Network Bandwidth & Burst Credits**:
   - Small EC2 instances (like `t4g.nano` or `t3.nano`) have low baseline network bandwidth (up to **5 Gbps burst** only while network credits last). Sustained multi-Gbps transfers will throttle down to baseline.
   - *Mitigation*: Scale up `instance_type` (e.g., `c7g.large` / `t4g.medium`) if sustained throughput matters.
2. **CPU / Packet-per-Second (PPS) Limits**:
   - Because `fck-nat` performs Linux kernel NAT (`nftables`/`iptables`) on an EC2 CPU, very high connection counts or high PPS workloads (e.g., thousands of concurrent short-lived connections) can saturate a 2-vCPU burstable `nano` instance.
3. **Single Point of Failure (SPOF) in Standalone Mode**:
   - This module deploys a **single EC2 instance + ENI** for simplicity and minimal cost. If the instance or underlying host fails, private subnet outbound internet stops until recreated via Terraform (or paired with an ASG in HA mode).
4. **Cross-AZ Latency & Cost**:
   - Deploy `public_subnet_id` in the **same Availability Zone** as your primary private subnet to avoid cross-AZ latency and $0.01/GB cross-AZ transfer fees.
5. **Maintenance Responsibility**:
   - Unlike a Managed NAT Gateway, you are responsible for periodic AMI refreshes or OS security updates (which can be done via AWS Systems Manager since `enable_ssm = true` by default).

---

## Ideal Use Cases

### Use `fck-nat` when:
- Building **dev, staging, QA, or sandbox** environments where $33+/mo per NAT Gateway is wasteful.
- Running **cost-sensitive startups, side projects, or low-to-moderate traffic** workloads (package updates, container pulls, outbound webhook/API calls).
- You want **Security Group-level visibility/filtering** on outbound NAT traffic.

### Stick with AWS Managed NAT Gateway (`enable_nat_gateway = true`) when:
- Running **mission-critical production** workloads requiring zero maintenance and managed high availability.
- Handling **high sustained throughput** (tens of Gbps up to 100 Gbps) or massive connection-per-second spikes.
- Strict compliance requires zero self-managed EC2 infrastructure in the network data path.

---

## Usage Examples

### 1. Paired with `components/vpc` (`enable_nat_gateway = false`)

```hcl
module "vpc" {
  source               = "github.com/Ajaytekam/aws_terraform_modules//components/vpc?ref=main"
  name                 = "app-dev"
  vpc_cidr             = "10.0.0.0/16"
  public_subnet_count  = 2
  private_subnet_count = 1
  enable_nat_gateway   = false
}

module "fck_nat" {
  source                  = "github.com/Ajaytekam/aws_terraform_modules//components/fck_nat?ref=main"
  name                    = "app-dev-fck-nat"
  vpc_id                  = module.vpc.vpc_id
  public_subnet_id        = module.vpc.public_subnet_ids[0]
  private_subnet_ids      = module.vpc.private_subnet_ids
  private_route_table_ids = [module.vpc.private_route_table_id]

  tags = {
    Environment = "dev"
    ManagedBy   = "Terraform"
  }
}
```

### 2. Existing VPC & Private Subnet (Auto-Discover Route Table)

```hcl
module "fck_nat" {
  source            = "github.com/Ajaytekam/aws_terraform_modules//components/fck_nat?ref=main"
  vpc_id            = "vpc-0123456789abcdef0"
  public_subnet_id  = "subnet-public-0123456789abcdef0"
  private_subnet_id = "subnet-private-0123456789abcdef0"
  architecture      = "x86_64"
  instance_type     = "t3.nano"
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
| `name` | Name prefix for the `fck-nat` instance and associated resources | `string` | `"fck-nat"` | no |
| `vpc_id` | ID of the VPC where the `fck-nat` instance will be deployed | `string` | n/a | yes |
| `public_subnet_id` | ID of the public subnet (with an Internet Gateway route) where the `fck-nat` instance and ENI will be created | `string` | n/a | yes |
| `private_subnet_id` | Optional single private subnet ID routed through `fck-nat` (used to scope SG ingress and optionally discover the private route table) | `string` | `null` | no |
| `private_subnet_ids` | List of private subnet IDs routed through `fck-nat` (used to scope SG ingress and optionally discover private route tables) | `list(string)` | `[]` | no |
| `private_route_table_id` | Optional single private route table ID to update with a `0.0.0.0/0` route targeting the `fck-nat` ENI | `string` | `null` | no |
| `private_route_table_ids` | List of private route table IDs to update with a `0.0.0.0/0` route targeting the `fck-nat` ENI | `list(string)` | `[]` | no |
| `create_private_route` | Whether to automatically add the `0.0.0.0/0` route targeting the `fck-nat` ENI to the private route table(s) | `bool` | `true` | no |
| `allowed_cidr_blocks` | Explicit CIDR blocks allowed to send traffic through `fck-nat` (defaults to private subnet CIDRs or VPC CIDR) | `list(string)` | `[]` | no |
| `architecture` | CPU architecture for the `fck-nat` AMI lookup (`arm64`, `x86_64`, or `amd64`) | `string` | `"arm64"` | no |
| `instance_type` | EC2 instance type for `fck-nat` (defaults to `t4g.nano` for `arm64` and `t3.nano` for `x86_64`/`amd64`) | `string` | `null` | no |
| `ami_id` | Optional custom `fck-nat` AMI ID (fetches latest official `fck-nat-al2023-*` AMI from owner `568608671756` if omitted) | `string` | `null` | no |
| `allocate_eip` | Whether to allocate and associate a new Elastic IP with the `fck-nat` ENI | `bool` | `true` | no |
| `eip_allocation_id` | Optional existing Elastic IP allocation ID to associate with the `fck-nat` ENI | `string` | `null` | no |
| `enable_ssm` | Whether to provision an IAM role and instance profile with `AmazonSSMManagedInstanceCore` | `bool` | `true` | no |
| `iam_instance_profile` | Optional existing IAM instance profile name to attach (overrides `enable_ssm`) | `string` | `null` | no |
| `key_name` | Optional EC2 Key Pair name for SSH access | `string` | `null` | no |
| `enable_ssh` | Whether to open port 22 on the `fck-nat` security group | `bool` | `false` | no |
| `ssh_allowed_cidr_blocks` | CIDR blocks allowed for inbound SSH access when `enable_ssh = true` | `list(string)` | `[]` | no |
| `tags` | Tags to attach to all `fck-nat` resources | `map(string)` | `{}` | no |

---

## Outputs

| Name | Description |
| :--- | :--- |
| `instance_id` | The ID of the `fck-nat` EC2 instance |
| `network_interface_id` | The ID of the `fck-nat` Elastic Network Interface (with `source_dest_check` disabled) |
| `security_group_id` | The ID of the security group attached to `fck-nat` |
| `public_ip` | Public IP address of the `fck-nat` instance (from Elastic IP if allocated) |
| `private_ip` | Private IP address of the `fck-nat` ENI in the public subnet |
| `eip_allocation_id` | Elastic IP allocation ID associated with `fck-nat` (`null` if no EIP is used) |
| `ami_id` | The `fck-nat` AMI ID used for the instance |
| `iam_instance_profile` | IAM instance profile name attached to `fck-nat` (`null` if disabled) |
| `routed_private_table_ids` | Private route table IDs updated with a `0.0.0.0/0` route to `fck-nat` |
