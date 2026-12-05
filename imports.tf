# Everything in this repo was adopted from the live tailnet; nothing was
# created. Once a resource is in state its import block is a no-op. The blocks
# stay so that a workstation with lost state re-adopts instead of trying to
# create (which the ACL refuses, and which would overwrite DNS and routes).

# Singletons: the provider ignores the id.
import {
  to = tailscale_acl.policy
  id = "acl"
}

import {
  to = tailscale_dns_configuration.dns
  id = "dns_configuration"
}

import {
  to = tailscale_tailnet_settings.settings
  id = "tailnet_settings"
}

# Per-device routes are imported by node ID.
import {
  to = tailscale_device_subnet_routes.aionios
  id = data.tailscale_device.aionios.node_id
}

import {
  to = tailscale_device_subnet_routes.german_vps
  id = data.tailscale_device.german_vps.node_id
}
