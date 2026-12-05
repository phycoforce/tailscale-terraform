# Tailnet DNS — the whole configuration in one resource.
#
# tailscale_dns_configuration is authoritative: it owns global nameservers,
# split DNS, search paths and both preferences, and a split-DNS domain added
# in the console shows up as drift. The per-piece resources
# (tailscale_dns_nameservers / _split_nameservers / _preferences /
# _search_paths) conflict with it and must never be added alongside. They
# also cannot express this tailnet: tailscale_dns_nameservers requires at
# least one nameserver, and here there are none.
#
# 🔴 Updates replace the whole DNS configuration, and destroy WIPES it —
# hence prevent_destroy.
#
# No global nameservers, and override_local_dns = false: devices keep their
# own resolvers for everything outside the tailnet and the split zones below.
#
# Split DNS: every zone is answered by the router (10.0.20.1), which tailnet
# devices reach through aionios's 10.0.20.0/24 subnet route (devices.tf). Any
# new split-horizon zone on the router must be added here too, and the
# member → 10.0.20.1:53 tests in policy.hujson must keep passing.
resource "tailscale_dns_configuration" "dns" {
  magic_dns          = true
  override_local_dns = false

  split_dns {
    domain = "internal"
    nameservers {
      address = "10.0.20.1"
    }
  }

  split_dns {
    domain = "lunarspark.io"
    nameservers {
      address = "10.0.20.1"
    }
  }

  split_dns {
    domain = "bunny.ac"
    nameservers {
      address = "10.0.20.1"
    }
  }

  lifecycle {
    prevent_destroy = true
  }
}
