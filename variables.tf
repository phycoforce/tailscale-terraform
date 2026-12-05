variable "oauth_client_id" {
  type        = string
  default     = null
  sensitive   = true
  description = "Tailscale OAuth client ID. Falls back to TAILSCALE_OAUTH_CLIENT_ID when null."
}

variable "oauth_client_secret" {
  type        = string
  default     = null
  sensitive   = true
  description = "Tailscale OAuth client secret. Falls back to TAILSCALE_OAUTH_CLIENT_SECRET when null."
}
