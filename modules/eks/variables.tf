
variable "organization" {
  description = "Organization name"
  type        = string
}
variable "cluster_name" {
  description = "EKS cluster name"
  type        = string
}
variable "cluster_version" {
  description = "EKS Kubernetes version"
  type        = string
}
variable "vpc_id" {
  description = "VPC to place the cluster in"
  type        = string
}
variable "private_subnet_ids" {
  description = "Private subnet IDs for nodes and the control-plane ENIs"
  type        = list(string)
}
variable "node_instance_types" {
  description = "Managed node group instance types"
  type        = list(string)
}
variable "capacity_type" {
  description = "Managed node group capacity type: ON_DEMAND or SPOT"
  type        = string
  validation {
    condition     = contains(["ON_DEMAND", "SPOT"], var.capacity_type)
    error_message = "capacity_type must be either ON_DEMAND or SPOT."
  }
}
variable "node_min" {
  description = "Managed node group min size"
  type        = number
}
variable "node_max" {
  description = "Managed node group max size"
  type        = number
}
variable "node_desired" {
  description = "Managed node group desired size"
  type        = number
}
variable "stage" {
  description = "Stage (dev/prod), used in tags"
  type        = string
}
variable "node_group_name" {
  description = "Name for the managed node group"
  type        = string
}
variable "launch_template_name" {
  description = "Name for the node group launch template"
  type        = string
}
variable "cluster_additional_security_group_ids" {
  description = "Additional security group IDs to attach to the EKS control-plane ENIs"
  type        = list(string)
  default     = []
}

# Backend app (IRSA) extra grants. Empty string -> that policy is not created (keeps prod unaffected
# until it sets its own values). IDs are passed in from the env; no hardcoded IDs in modules/.
variable "route53_zone_id" {
  description = "Route 53 hosted zone the backend app writes records into (e.g. workspace subdomains). Empty disables the route53 grant."
  type        = string
}
variable "cognito_user_pool_id" {
  description = "Cognito user pool the backend app manages group membership in. Empty disables the cognito grant."
  type        = string
}
