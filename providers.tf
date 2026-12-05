terraform {
  required_version = ">= 1.12.0"
  required_providers {
    tailscale = {
      source  = "tailscale/tailscale"
      version = "0.30.0"
    }
  }
}

# Auth is an OAuth client (admin console → Settings → Trust credentials) with
# scopes policy_file, dns, devices:core:read and devices:routes — nothing that
# can mint auth keys or touch other devices' settings. terraform.tfvars.tpl
# holds op:// references that the justfile resolves from 1Password and passes
# as -var-file=<(...). With no var file, export TAILSCALE_OAUTH_CLIENT_ID /
# TAILSCALE_OAUTH_CLIENT_SECRET instead.
#
# tailnet is deliberately unset: the provider defaults to the tailnet that owns
# the credential.
provider "tailscale" {
  oauth_client_id     = var.oauth_client_id
  oauth_client_secret = var.oauth_client_secret
}
