# AWS EKS Zero-Downtime Infrastructure

Terraform infrastructure-as-code that provisions a production-style Amazon EKS
platform on AWS, built for the **AWS Community Day** demo. It stands up the full
network, a private EKS cluster, container registry, CI/CD identity, and all the
IAM (IRSA) roles the in-cluster controllers need for zero-downtime, GitOps-driven
deployments.

---

> ## 🎤 Conference talk
>
> ### Zero-Downtime at Scale on AWS — AI-Driven GitOps with Argo CD and Amazon EKS
>
> **Speaker:** Arif Hossen
>
> **Event:** AWS Community Day Bangladesh 2026
> **Date:** 12 December 2026
> **Venue:** Independent University, Bangladesh (IUB), Dhaka
>
> This repository is the live demonstration accompanying the talk — the Terraform
> that provisions the EKS platform the deployment story is told on top of.

---

## Table of contents

- [Conference talk](#-conference-talk)
- [Overview](#overview)
- [Architecture](#architecture)
- [Repository layout](#repository-layout)
- [What gets created](#what-gets-created)
- [Prerequisites](#prerequisites)
- [Getting started](#getting-started)
- [Configuration](#configuration)
- [Outputs](#outputs)
- [Operational notes](#operational-notes)
- [Cleanup](#cleanup)
- [Reference repositories](#reference-repositories)

---

## Overview

This repository is organized as a set of reusable Terraform **modules** that are
composed by per-environment **root configurations**. The `demo` environment wires
everything together and stores state remotely in S3 with DynamoDB locking.

| Property | Value |
| --- | --- |
| Cloud | AWS |
| Region | `ap-southeast-1` (Singapore) |
| Orchestrator | Amazon EKS (Kubernetes `1.36`) |
| IaC tool | Terraform (`hashicorp/aws ~> 5.95`) |
| State backend | S3 + DynamoDB lock table |
| Identity model | IRSA (IAM Roles for Service Accounts) + GitHub OIDC |

---

## Architecture

```
                          Internet
                              │
                     ┌────────┴────────┐
                     │ Internet Gateway│
                     └────────┬────────┘
            ┌─────────────────┴──────────────────┐
            │                VPC 10.0.0.0/16      │
            │                                     │
   ┌────────┴────────┐                   ┌────────┴────────┐
   │  Public subnets │                   │ Private subnets │
   │  10.0.1/2.0/24  │   NAT Gateway ◄───┤ 10.0.3/4.0/24   │
   │  (AZ a / b)     │───────────────────┤  (AZ a / b)     │
   └─────────────────┘                   │                 │
                                         │  EKS managed    │
                                         │  node group     │
                                         │  (SPOT t3.large)│
                                         └────────┬────────┘
                                                  │
                              ┌───────────────────┴───────────────────┐
                              │        EKS control plane (private)     │
                              │   OIDC provider → IRSA roles:          │
                              │   ALB controller · External Secrets ·  │
                              │   Karpenter · Backend app · Loki ·     │
                              │   Tempo · Grafana · Canary analyst     │
                              └────────────────────────────────────────┘
```

- **Worker nodes run in private subnets** and reach the internet (ECR, EKS API,
  package mirrors) only through the NAT gateway.
- **EKS API endpoint** is exposed both privately and publicly; the additional
  cluster security group allows `443` from the bastion security group.
- **VPC Flow Logs** stream to CloudWatch for network auditing.

---

## Repository layout

```
.
├── environments/
│   └── demo/                 # Root config for the demo environment
│       ├── main.tf           # Calls ../../modules with env values
│       ├── variables.tf      # Env variable declarations
│       ├── terraform.tfvars  # Env values (region, CIDRs, EKS sizing, OIDC subs)
│       └── backend.tf        # S3 remote state + DynamoDB lock
└── modules/
    ├── main.tf               # Root module wiring all sub-modules together
    ├── variables.tf          # Shared input variables
    ├── provider.tf           # AWS + GitHub providers, default tags
    ├── vpc/                  # VPC, subnets, IGW, NAT, routes, flow logs
    ├── security-group/       # ALB, EC2, bastion, RDS, Lambda, EKS SGs
    ├── eks/                  # EKS cluster, node group, addons, IRSA, observability
    ├── ecr/                  # Elastic Container Registry repository
    ├── s3/                   # Pipeline + Lambda artifact buckets
    ├── iam/                  # CodePipeline / CodeBuild / CodeDeploy / EC2 roles
    ├── cloudwatch-logs/      # Log groups + retention
    └── github-oidc/          # GitHub Actions OIDC provider + CI / Bedrock roles
```

---

## What gets created

| Module | Key resources |
| --- | --- |
| `vpc` | VPC, 2 public + 2 private subnets across two AZs, Internet Gateway, NAT gateway + EIP, route tables, DB subnet group, VPC Flow Logs → CloudWatch |
| `security-group` | Security groups for ALB, application EC2, bastion, PostgreSQL/RDS, VPC-Lambda, and the EKS control plane |
| `eks` | Managed EKS cluster (private + public endpoint), one managed node group (SPOT `t3.large`), core addons (CoreDNS, kube-proxy, VPC CNI, EBS CSI), and IRSA roles |
| `ecr` | ECR repository for application container images |
| `s3` | Versioned, encrypted, private buckets for CodePipeline and Lambda artifacts |
| `iam` | CodePipeline, CodeBuild, CodeDeploy, and EC2 instance-profile roles, plus optional SNS notification role |
| `cloudwatch-logs` | Log groups with configurable retention |
| `github-oidc` | Account-global GitHub Actions OIDC provider, an ECR push/pull CI role, and a Bedrock-only "GitOps change bot" role |

### IRSA roles provisioned by the `eks` module

- **AWS Load Balancer Controller** — manages ALBs/NLBs from Kubernetes `Ingress`.
- **External Secrets Operator** — reads app secrets from Secrets Manager.
- **Karpenter** — just-in-time node provisioning (controller IRSA + node role + interruption queue).
- **Backend app** — Secrets Manager, Route 53 record writes, and Cognito group management via IRSA.
- **Loki / Tempo** — S3-backed log and trace storage (with lifecycle expiration).
- **Grafana** — CloudWatch metrics and Logs Insights datasource access.
- **Canary analyst** — invokes Claude on Amazon Bedrock to explain each Argo Rollouts canary step.

---

## Prerequisites

| Tool | Version |
| --- | --- |
| [Terraform](https://developer.hashicorp.com/terraform/downloads) | `>= 1.5` |
| [AWS CLI](https://docs.aws.amazon.com/cli/latest/userguide/getting-started-install.html) | `v2` |
| [kubectl](https://kubernetes.io/docs/tasks/tools/) | matching EKS `1.36` |

You also need:

- An AWS account and a configured named profile (the demo uses `developersandbox`).
- A pre-existing S3 bucket and DynamoDB lock table for remote state (see
  [`backend.tf`](environments/demo/backend.tf)).
- Permissions to create VPC, EKS, IAM, ECR, S3, and CloudWatch resources.

---

## Getting started

All commands are run from the environment directory.

### 1. Initialize

```bash
cd environments/demo
terraform init
```

### 2. Review the plan

```bash
terraform plan -var-file=terraform.tfvars
```

### 3. Apply

```bash
terraform apply -var-file=terraform.tfvars
```

### 4. Connect to the cluster

```bash
aws eks update-kubeconfig \
  --name awscd_eks_cluster_demo \
  --region ap-southeast-1 \
  --profile developersandbox

kubectl get nodes
```

> **Note:** The EKS API endpoint is private as well as public. If public access is
> locked down in your environment, tunnel through the bastion host before running
> `kubectl`.

---

## Configuration

Environment values live in
[`environments/demo/terraform.tfvars`](environments/demo/terraform.tfvars).
The most commonly adjusted inputs:

| Variable | Description | Demo value |
| --- | --- | --- |
| `region` | AWS region | `ap-southeast-1` |
| `stage` | Environment name used in resource names and tags | `demo` |
| `aws_profile` | AWS CLI profile | `developersandbox` |
| `organization` / `project_name` | Naming prefixes | `awscd` / `eks-demo` |
| `cidr_block` | VPC CIDR | `10.0.0.0/16` |
| `cluster_version` | EKS Kubernetes version | `1.36` |
| `node_instance_types` | Node group instance types | `["t3.large"]` |
| `node_capacity_type` | `SPOT` or `ON_DEMAND` | `SPOT` |
| `node_min` / `node_desired` / `node_max` | Node group autoscaling bounds | `1` / `2` / `3` |
| `manage_github_oidc` | Create the GitHub OIDC provider + CI role | `true` |
| `github_subs` | Repo subject claims allowed to assume the CI role | see tfvars |
| `bedrock_github_subs` | Repo subject claims for the Bedrock GitOps-bot role | see tfvars |

Resources follow the naming convention
`<organization>_<project_name>_<resource>_<stage>` and inherit a common set of
[default tags](modules/provider.tf) (`Environment`, `Project`, `Owner`,
`CostCenter`, `ManagedBy`, `Schedule`).

> **Security:** `terraform.tfvars` is committed with placeholder values for the
> demo. Keep real secrets (`github_token`, production account IDs, etc.) out of
> version control — use environment variables, `-var`, or a secrets manager.

---

## Outputs

After `apply`, the `eks` module exposes values you plug into Helm charts and
Kubernetes manifests:

| Output | Use |
| --- | --- |
| `cluster_name`, `cluster_endpoint` | kubeconfig / cluster access |
| `cluster_certificate_authority_data` | kubeconfig CA |
| `oidc_provider_arn` | wiring additional IRSA roles |
| `node_security_group_id` | node-to-node / pod-to-pod rules |
| `alb_controller_role_arn` | ALB controller `ServiceAccount` annotation |
| `external_secrets_role_arn` | External Secrets `ServiceAccount` annotation |
| `karpenter_controller_role_arn`, `karpenter_node_iam_role_name`, `karpenter_queue_name` | Karpenter chart values |
| `backend_app_role_arn` | backend app `ServiceAccount` annotation |
| `loki_bucket`, `tempo_bucket`, `loki_app_role_arn`, `tempo_app_role_arn` | observability storage |
| `canary_analyst_role_arn` | AI canary analysis job |

Inspect them with:

```bash
terraform output
```

---

## Operational notes

- **Node-to-node traffic.** The node security group allows all traffic between
  nodes and pods (`self = true`). Without this, kube-proxy drops `NodePort`
  forwarding to pods on another node and roughly half of load-balanced requests
  time out.
- **NAT gateway is required.** Private worker nodes pull bootstrap images (VPC
  CNI, kube-proxy, pause) and reach the EKS API through the NAT gateway; without
  it, nodes never join the cluster.
- **GitHub OIDC provider is account-global.** Create it once (from a single
  environment) and set `create_oidc_provider = false` elsewhere to avoid a
  collision.
- **IAM policy `description` is immutable.** On `aws_iam_policy`, `description` is
  `ForceNew` — editing it destroys and recreates the policy (409 name collision).
  Change only the policy document.

---

## Cleanup

Destroying tears down the cluster, networking, and all IAM/ECR/S3 resources
created by this configuration:

```bash
cd environments/demo
terraform destroy -var-file=terraform.tfvars
```

> Non-production artifact buckets use `force_destroy = true` so they are removed
> even when non-empty. Production (`stage = "prod"`) buckets are retained to
> prevent accidental data loss.

---

## Reference repositories

This infrastructure is part of a three-repository, GitOps-driven stack:

| Repository | Purpose | Link |
| --- | --- | --- |
| **Infra** | Terraform IaC for the AWS platform (this repo) | https://github.com/arifhossen/aws-eks-zero-downtime-infra |
| **GitOps** | Kubernetes manifests and Argo CD applications reconciled onto the cluster | https://github.com/arifhossen/aws-eks-zero-downtime-gitops |
| **Frontend** | Application source and container build pushed to ECR | https://github.com/arifhossen/aws-eks-zero-downtime-frontend |

---

<sub>Maintained with Terraform · AWS Community Day demo infrastructure.</sub>
