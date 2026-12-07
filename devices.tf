# Devices are looked up by MagicDNS name and never managed as a whole: only
# their enabled routes are in state. The postconditions below are read-only
# guards on facts that live outside Terraform's write scope; a violation
# fails the plan (and `mise run drift`), it does not try to fix anything.

locals {
  tailnet_domain = "tailba8af.ts.net"
}

# aionios — Tailscale app on TrueNAS. Subnet router for the server VLAN and
# an exit node.
data "tailscale_device" "aionios" {
  name = "aionios.${local.tailnet_domain}"

  lifecycle {
    postcondition {
      condition     = self.key_expiry_disabled
      error_message = "aionios: key expiry is enabled again. The node (and with it the 10.0.20.0/24 route and tailnet DNS) drops off when the key expires. Disable key expiry in the admin console."
    }
  }
}

# german-vps — Hetzner VPS, exit node. Re-auths with TS_AUTH_ONCE plus an
# OAuth key and must come back as tag:container. If it ever joined untagged it
# would be a member device owned by Aaron, picking up the member grants, and
# the "tag:container has no grants" isolation would silently stop applying.
data "tailscale_device" "german_vps" {
  name = "german-vps.${local.tailnet_domain}"

  lifecycle {
    postcondition {
      condition     = self.tags == toset(["tag:container"])
      error_message = "german-vps: tags are not exactly [tag:container]. Its isolation from the tailnet depends on that tag. Re-tag it before doing anything else."
    }
    postcondition {
      condition     = self.key_expiry_disabled
      error_message = "german-vps: key expiry is enabled again. Disable it in the admin console, or the away-from-home admin path expires with the key."
    }
  }
}

# Enabled routes. Advertising happens on the device; this resource only
# approves. Anything approved in the console shows up here as drift.
#
# 🔴 Exit nodes are switched on by approving 0.0.0.0/0 and ::/0. Dropping
# either from a list below silently turns that node's exit node off. Both
# exit nodes are used when away from home.
resource "tailscale_device_subnet_routes" "aionios" {
  device_id = data.tailscale_device.aionios.node_id
  routes = [
    "0.0.0.0/0", # exit node
    "::/0",      # exit node
    # Server VLAN. Carries tailnet DNS (10.0.20.1:53) for every split zone in
    # dns.tf, so it has to stay.
    "10.0.20.0/24",
  ]
  # 192.168.0.0/24 is deliberately absent: the route is dead. It was
  # un-approved and then removed from the TrueNAS app's advertised routes on
  # 2026-12-05. Don't approve it again if it reappears.

  lifecycle {
    prevent_destroy = true
  }
}

resource "tailscale_device_subnet_routes" "german_vps" {
  device_id = data.tailscale_device.german_vps.node_id
  routes = [
    "0.0.0.0/0", # exit node
    "::/0",      # exit node
  ]

  lifecycle {
    prevent_destroy = true
  }
}
