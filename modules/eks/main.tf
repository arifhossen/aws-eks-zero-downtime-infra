# EKS cluster (private) built on the existing VPC/private subnets.
module "eks" {
  source  = "terraform-aws-modules/eks/aws"
  version = "~> 20.31"

  cluster_name    = var.cluster_name
  cluster_version = var.cluster_version

  vpc_id     = var.vpc_id
  subnet_ids = var.private_subnet_ids

  cluster_endpoint_public_access  = true # private API; reach via bastion/VPN
  cluster_endpoint_private_access = true

  # Additional SG on the control-plane ENIs.
  cluster_additional_security_group_ids = var.cluster_additional_security_group_ids

  # VPC CNI pods share the node SG. Without this, kube-proxy forwarding from the ELB
  # NodePort to a pod on the other node is dropped (about half the requests time out).
  node_security_group_additional_rules = {
    ingress_self_all = {
      description = "Node to node and pod to pod, all ports"
      protocol    = "-1"
      from_port   = 0
      to_port     = 0
      type        = "ingress"
      self        = true
    }
  }

  enable_irsa                              = true
  enable_cluster_creator_admin_permissions = true

  # Single managed node group for the cluster.
  eks_managed_node_groups = {
    compute = {
      name                            = var.node_group_name
      use_name_prefix                 = false
      launch_template_name            = var.launch_template_name
      launch_template_use_name_prefix = false
      instance_types                  = var.node_instance_types
      capacity_type                   = var.capacity_type
      min_size                        = var.node_min
      max_size                        = var.node_max
      desired_size                    = var.node_desired
      iam_role_additional_policies = {
        AmazonEBSCSIDriverPolicy = "arn:aws:iam::aws:policy/service-role/AmazonEBSCSIDriverPolicy"
        CloudWatch               = aws_iam_policy.node_cloudwatch.arn
      }
    }
  }

  cluster_addons = {
    coredns            = {}
    kube-proxy         = {}
    vpc-cni            = { before_compute = true }
    aws-ebs-csi-driver = {}
  }

  tags = {
    Stage   = var.stage
    Cluster = var.cluster_name
  }
}

# Lets EKS worker nodes read CloudWatch metrics and logs for the Grafana
# CloudWatch datasource (and CloudWatch agent / Container Insights). These
# read/query actions do not support resource-level scoping, so Resource = "*".
# NOTE: do not change `description` — it is ForceNew on aws_iam_policy and would
# destroy/recreate the policy (409 name collision). Only edit the policy document.
resource "aws_iam_policy" "node_cloudwatch" {
  name        = "${var.organization}-eks-node-cloudwatch-${var.stage}"
  description = "Allow EKS worker nodes to list CloudWatch metrics and describe log groups"
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect = "Allow"
      Action = [
        "cloudwatch:ListMetrics",
        "cloudwatch:GetMetricData",
        "cloudwatch:GetMetricStatistics",
        "cloudwatch:DescribeAlarms",
        "cloudwatch:DescribeAlarmsForMetric",
        "cloudwatch:DescribeAlarmHistory",
        "cloudwatch:GetInsightRuleReport",
        "logs:DescribeLogGroups",
        "logs:GetLogGroupFields",
        "logs:StartQuery",
        "logs:StopQuery",
        "logs:GetQueryResults",
        "logs:GetLogEvents",
        "ec2:DescribeTags",
        "ec2:DescribeInstances",
        "ec2:DescribeRegions",
        "tag:GetResources",
      ]
      Resource = "*"
    }]
  })
  tags = {
    Stage   = var.stage
    Cluster = var.cluster_name
  }
}
