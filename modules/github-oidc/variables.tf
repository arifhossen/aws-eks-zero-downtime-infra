variable "create_oidc_provider" {
  description = "Create the account-global GitHub OIDC provider (only ONE allowed per account; true in dev, false in prod)"
  type        = bool
  default     = false
}

# Naming inputs — the role name is unique per stage so dev and prod do not collide in the same account.
variable "organization" {
  type = string
}
variable "stage" {
  type = string
}
variable "role_name" {
  description = "Optional explicit override. Empty -> <organization>-gha-ecr-<stage>"
  type        = string
  default     = ""
}

variable "github_subs" {
  # Repos allowed to assume the CI role via GitHub OIDC.
  # Source of truth is environments/<env>/terraform.tfvars (threaded through the root module).
  #   standard subject format: repo:OWNER/REPO:*
  description = "Allowed OIDC sub claims"
  type        = list(string)
  default     = []
}

variable "bedrock_github_subs" {
  # Repos allowed to assume the Bedrock-only role (the gitops change bot).
  description = "Allowed OIDC sub claims for <organization>-gha-bedrock-<stage>; empty = no role"
  type        = list(string)
  default     = []
}
