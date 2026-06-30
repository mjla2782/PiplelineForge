# PipelineForge Multi-Cloud DevOps Foundation

> **Phase 3 — Azure Networking + VMSS + CI/CD Scaffolding**
> One-click multi-cloud environment setups for B2B startups and scale-ups.

## Quick Start

### Prerequisites

- **AWS Account** with IAM admin access (for bootstrapping the OIDC role)
- **GCP Project** with Workload Identity Federation configured
- **Azure Subscription** with Azure AD application for OIDC federation
- **GitHub Repository** created from this template
- **Terraform** v1.8+ (local, or use the CI/CD pipelines)

### AWS: Deploy Dev Environment

```bash
# 1. Bootstrap state backend
chmod +x scripts/bootstrap.sh
./scripts/bootstrap.sh dev us-east-1

# 2. Deploy
cd environments/dev/aws
terraform init -reconfigure -backend-config=backend.hcl
terraform plan
terraform apply
```

Or push to `main` → CI auto-applies to dev.

### GCP: Deploy Dev Environment

```bash
# 1. Set your project
export GCP_PROJECT_ID="your-project-id"

# 2. Create GCS state bucket
gsutil mb -l us-central1 "gs://tfstate-pf-dev-gcp-$(openssl rand -hex 4)"
gsutil versioning set on "gs://tfstate-pf-dev-gcp-*"

# 3. Deploy
cd environments/dev/gcp
terraform init -reconfigure
terraform plan -var="project_id=$GCP_PROJECT_ID"
terraform apply -var="project_id=$GCP_PROJECT_ID"
```

Or use the **Init Environment — GCP** workflow, then push to `main`.

### Azure: Deploy Dev Environment

```bash
# 1. Authenticate
az login

# 2. Create resource group and state storage
az group create --name tfstate-pf-dev-rg --location eastus2
az storage account create --name "tfstatepf$(openssl rand -hex 4)" \
  --resource-group tfstate-pf-dev-rg --location eastus2 --sku Standard_LRS

# 3. Deploy
cd environments/dev/azure
terraform init -reconfigure
terraform plan
terraform apply
```

Or use the **Init Environment — Azure** workflow, then push to `main`.

## Repository Structure

```
├── .github/workflows/              # CI/CD pipeline templates
│   ├── init-environment.yaml       # Bootstrap AWS state backend
│   ├── init-environment-gcp.yaml   # Bootstrap GCP state backend
│   ├── init-environment-azure.yaml # Bootstrap Azure state backend (NEW)
│   ├── pr-plan.yaml                # terraform plan on PRs (AWS + GCP + Azure)
│   ├── apply-dev.yaml              # Auto-apply AWS on merge to main
│   ├── apply-dev-gcp.yaml          # Auto-apply GCP on merge to main
│   ├── apply-dev-azure.yaml        # Auto-apply Azure on merge to main (NEW)
│   ├── apply-staging.yaml          # Manual gate + apply to staging
│   ├── apply-prod.yaml             # Manual gate + MFA + apply to prod
│   ├── destroy-environment.yaml
│   └── drift-detection.yaml
├── modules/
│   ├── aws/
│   │   ├── networking/             # VPC, subnets, NAT, IGW, flow logs, endpoints
│   │   └── compute/
│   │       ├── ec2/                # Launch template, ASG, CloudWatch scaling alarms
│   │       └── eks/                # EKS cluster, managed node groups, IRSA, add-ons
│   ├── gcp/
│   │   ├── networking/             # VPC, subnets, Cloud NAT, flow logs, firewall rules
│   │   └── compute/
│   │       ├── gce/                # Instance template, MIG, health check, autoscaler
│   │       └── gke/                # GKE cluster, node pools, Workload Identity
│   └── azure/
│       ├── networking/             # VNet, subnets, NAT Gateway, NSG flow logs, service endpoints (NEW)
│       └── compute/vmss/           # VMSS, load balancer, health probe, autoscale (NEW)
├── environments/
│   ├── dev/
│   │   ├── aws/                    # AWS dev — EC2 + EKS
│   │   ├── gcp/                    # GCP dev — GCE + GKE
│   │   └── azure/                  # Azure dev — AKS
│   ├── staging/                    # (future)
│   └── prod/                       # (future)
├── global/
│   ├── iam/                        # OIDC roles for GitHub Actions (AWS)
│   └── terraform.tf                # Root provider config
├── scripts/
│   ├── bootstrap.sh                # One-time: create AWS state backend
│   └── promote.sh                  # Promote config across environments
├── .tflint.hcl                     # Terraform linter
├── .checkov.yml                    # Security scanner
└── README.md
```

## Module Interface

All cloud modules expose a **standard output interface** for consistency across clouds:

### Networking Outputs

| Output | AWS | GCP | Azure |
| :--- | :--- | :--- | :--- |
| `vpc_id` / `vnet_id` | VPC ID | VPC self-link | VNet ID |
| `public_subnet_ids` | Public subnet IDs | Public subnet self-links | Public subnet IDs |
| `private_subnet_ids` | Private subnet IDs | Private subnet self-links | Private subnet IDs |
| `database_subnet_ids` | Database subnet IDs | Database subnet self-links | Database subnet IDs |
| `public_subnet_cidrs` | Public CIDR blocks | Public CIDR blocks | Public CIDR blocks |
| `private_subnet_cidrs` | Private CIDR blocks | Private CIDR blocks | Private CIDR blocks |
| `nat_gateway_ips` | NAT Gateway EIPs | (auto-allocated, not exposed) | NAT Gateway PIP |
| `availability_zones` | AZs used | Zone list in region | Fault domains (1-3) |

### Compute Outputs (EC2 / GCE / VMSS)

| Output | AWS (EC2) | GCP (GCE) | Azure (VMSS) |
| :--- | :--- | :--- | :--- |
| `autoscaling_group_name` / `vmss_name` | ASG name | MIG name | VMSS name |
| `launch_template_id` / `vmss_id` | Launch template ID | Instance template self-link | VMSS ID |
| `instance_group_self_link` | — | MIG instance group self-link | — |
| `health_check_id` / `health_probe_id` | — | Health check ID | LB probe ID |
| `autoscaler_name` | — | Autoscaler name | Autoscale setting name |
| `load_balancer_public_ip` | — | — | LB public IP |

### Container Orchestration Outputs (EKS / GKE / AKS)

| Output | AWS (EKS) | GCP (GKE) | Azure (AKS) |
| :--- | :--- | :--- | :--- |
| `cluster_name` | EKS cluster name | GKE cluster name | AKS cluster name |
| `cluster_endpoint` | API server URL | API server URL | API server host |
| `cluster_version` | Kubernetes version | Kubernetes version | Kubernetes version |
| `kubeconfig` | Config with `aws eks get-token` | Config with `gke-gcloud-auth-plugin` | Raw kubeconfig |
| `cluster_ca_certificate` | Base64 CA cert | Base64 CA cert | Via kube_config block |
| `oidc_issuer_url` | OIDC issuer URL | Workload Identity pool | OIDC issuer URL |
| `node_pool_names` | Managed node group names | Node pool names | All node pool names |

## Cloud-Specific Architecture

### AWS
- **VPC**: 10.0.0.0/16 with public/private/database subnets across 2-3 AZs
- **NAT**: Single NAT Gateway for dev (cost-saving) or multi-AZ for prod
- **Compute**: Auto Scaling Group with Launch Template, CloudWatch CPU alarms (75%/25%)
- **VPC Endpoints**: S3, DynamoDB, SSM, ECR (optional, for private subnets)
- **Flow Logs**: VPC Flow Logs → CloudWatch Logs (30-day retention)

### GCP
- **VPC**: Custom mode with public/private/database subnets, regional routing
- **NAT**: Cloud Router + Cloud NAT with auto-allocated IPs for private subnets
- **Compute (GCE)**: Regional Managed Instance Group with health checks and autoscaler (CPU target: 75%)
- **Container (GKE)**: Standard cluster with VPC-native, Workload Identity, private nodes, node pool autoscaling
- **Private Google Access**: Enabled on all subnets
- **Firewall**: IAP SSH access, health check ranges, HTTP/HTTPS, internal VPC traffic
- **Flow Logs**: VPC Flow Logs (10-min aggregation, 50% sampling)

### Azure
- **VNet**: 10.0.0.0/16 with public/private/database subnets, regional deployment
- **NAT**: NAT Gateway with static public IP for private subnet outbound connectivity
- **Compute**: VMSS with Standard Load Balancer, HTTP health probes, and CPU-based autoscale (75%/25%)
- **NSG**: Network Security Groups per subnet tier with explicit allow/deny rules
- **Flow Logs**: NSG Flow Logs with Traffic Analytics via Log Analytics Workspace (30-day retention)
- **Service Endpoints**: Optional: Storage, SQL, KeyVault, ContainerRegistry
- **Auth**: OIDC via Azure AD workload identity federation for CI/CD

### Azure
- **Container (AKS)**: Azure CNI with Calico network policy, system + user node pools, cluster autoscaler
- **Identity**: Managed Identity (no service principal needed), Azure AD RBAC integration
- **Secrets**: Key Vault CSI driver for pod-level secrets
- **OIDC**: OIDC issuer for Workload Identity Federation
- **Network**: Azure CNI with service CIDR 10.0.0.0/16, standard LB with managed outbound IPs

## CI/CD Pipeline Flow

```
PR opened → terraform fmt + validate + plan (AWS + GCP + Azure) → PR comments
     ↓ (merge to main)
Auto-apply dev (AWS + GCP + Azure) → Slack notification
     ↓ (manual promote)
Gated apply staging → team lead approves
     ↓ (manual promote)
Gated apply prod → CTO approves + MFA
```

## Environment Promotion

| Environment | Apply Trigger | Gate | AWS State Backend | GCP State Backend | Azure State Backend |
| :--- | :--- | :--- | :--- | :--- | :--- |
| Dev | Auto on merge to `main` | CI checks pass | S3 `tfstate-pf-dev-*` | GCS `tfstate-pf-dev-gcp-*` | Azure Storage `tfstate-pf-dev-*` |
| Staging | Manual workflow dispatch | Team lead approval | S3 `tfstate-pf-staging-*` | GCS `tfstate-pf-staging-gcp-*` | Azure Storage `tfstate-pf-staging-*` |
| Prod | Manual workflow dispatch | CTO approval + MFA | S3 `tfstate-pf-prod-*` | GCS `tfstate-pf-prod-gcp-*` | Azure Storage `tfstate-pf-prod-*` |

## Security

| Concern | AWS | GCP | Azure |
| :--- | :--- | :--- | :--- |
| **State encryption** | S3 SSE-AES256 | GCS server-side encryption | Azure Storage SSE |
| **State locking** | DynamoDB (PAY_PER_REQUEST) | GCS object versioning | Lease blob |
| **Auth** | GitHub OIDC → IAM role | GitHub WIF → service account | Azure AD OIDC → managed identity |
| **Secrets** | AWS Secrets Manager | GCP Secret Manager | Azure Key Vault |
| **Scanning** | `checkov` blocks CRITICAL/HIGH in PRs | `checkov` blocks CRITICAL/HIGH | `checkov` blocks CRITICAL/HIGH |
| **Network isolation** | Private subnets, no public IPs | Private subnets, Cloud NAT | Private subnets, NAT Gateway |

## Next Phases

| Phase | Scope | Est. Hours |
| :--- | :--- | :--- |
| **Phase 1** ✅ | AWS networking + EC2 + CI/CD | 40 |
| **Phase 2** ✅ | GCP networking + GCE + CI/CD | 40 |
| **Phase 3** ✅ | Azure networking + VMSS + CI/CD | 30 |
| **Phase 4** ✅ | EKS/GKE/AKS container orchestration | 30 |
| **Phase 5** | Serverless, DB modules, drift detection | 25 |
| **Phase 6** | Pulumi TypeScript port | 25 |

---

*Built by PipelineForge — Full-stack automation engineering for growing companies.*