# Tailnet-wide settings. Only the attributes set here are managed: for
# anything left unset the provider keeps the state value, and its updates send
# only the fields that changed (provider 0.30.0, source-verified). Destroy is a
# no-op on the tailnet; it only drops the resource from state.
#
# With this repo's OAuth scopes, the settings API returns only the policy-file
# fields. Every other setting (device/user approval, key duration, HTTPS, …)
# reads back as a zero value in state, so leave those unset here unless the
# OAuth client is given the scope that covers them.
resource "tailscale_tailnet_settings" "settings" {
  # Locks the admin console's policy editor, so this repo is the only writer of
  # the policy and nothing is lost to the next apply. API writes (tofu) are
  # unaffected. Emergency edit without tofu: switch this off in the console,
  # make the edit, then bring policy.hujson back in line and re-apply.
  acls_externally_managed_on = true
  acls_external_link         = "https://github.com/phycoforce/tailscale-terraform/blob/main/policy.hujson"

  lifecycle {
    prevent_destroy = true
  }
}
