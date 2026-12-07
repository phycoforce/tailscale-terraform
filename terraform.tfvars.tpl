# Rendered at run time by `mise run template` (op inject) and streamed to tofu as
# -var-file=<(...); the resolved values are never written to disk. Secrets live
# in the 1Password "tailscale" vault.
#
# OAuth client scopes: policy_file, dns, devices:core:read, devices:routes.

oauth_client_id     = "op://tailscale/tailscale-terraform/OAUTH_CLIENT_ID"
oauth_client_secret = "op://tailscale/tailscale-terraform/OAUTH_CLIENT_SECRET"
