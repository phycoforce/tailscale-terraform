# The whole tailnet policy file. The rules themselves live in policy.hujson;
# the invariants they carry are listed in the README.
#
# 🔴 tailscale_acl REPLACES the entire policy on every write — there is no
# merge, and the provider's update sends no ETag, so a console edit made
# between `plan` and `apply` is silently overwritten. Plan, read the diff,
# apply exactly that plan file (`mise run apply`).
#
# Diffing (provider 0.30.0, source-verified): config and state are both run
# through hujson.Format() before comparison, so indentation/alignment
# differences are ignored, but comment TEXT is not — comments are managed
# content, and a comment edited in the console shows up as drift.
#
# Every plan also sends policy.hujson to Tailscale's validate endpoint, which
# runs the `tests` block. A failing test fails the plan before anything can be
# applied, so the tests are the real guard on the policy — extend them, never
# trim them.
#
# Deliberately unset: overwrite_existing_content (import is the only way in;
# create is refused against a non-default policy) and reset_acl_on_destroy.
resource "tailscale_acl" "policy" {
  acl = file("${path.module}/policy.hujson")

  lifecycle {
    prevent_destroy = true
  }
}
