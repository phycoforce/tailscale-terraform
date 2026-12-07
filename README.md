# tailnet

The Tailscale tailnet (`tailba8af.ts.net`) as code, managed with
[OpenTofu](https://opentofu.org/) and the
[tailscale/tailscale](https://search.opentofu.org/provider/tailscale/tailscale)
provider (pinned to **0.30.0**). The point is drift detection and change
history for a policy that is now security-critical.

**Managed** (all adopted by import; nothing was created):

| File | Resource | What |
|---|---|---|
| `acl.tf` + `policy.hujson` | `tailscale_acl.policy` | The whole policy file |
| `dns.tf` | `tailscale_dns_configuration.dns` | MagicDNS, (no) global nameservers, split DNS |
| `devices.tf` | `tailscale_device_subnet_routes.*` | Enabled routes on aionios and german-vps |
| `settings.tf` | `tailscale_tailnet_settings.settings` | Admin-console policy editor locked |

`devices.tf` also asserts, without managing them, that both servers have key
expiry disabled and that german-vps is tagged exactly `tag:container`.

**Deliberately not managed**: auth keys, OAuth clients and tailnet keys (this
keeps secrets out of state), device tags and key expiry (asserted read-only
instead, so the credential needs no `devices:core` write scope), and
advertised routes (set on the device itself).

## Day-to-day usage

```sh
mise tasks       # list tasks
mise run plan    # preview; also runs the policy's tests via Tailscale's validate API
mise run apply   # plan → confirm → apply exactly that plan file
mise run drift   # clean / DRIFT / ERROR in one line
```

Extra arguments go straight to tofu, e.g.
`mise run plan -target=tailscale_acl.policy` or `mise run init -upgrade`. For
`apply` they go to the plan step, so the confirmation still covers exactly
what gets applied.

**The target after every change is an empty plan.** After `apply`, `plan`
must say "No changes". Edit the policy only in `policy.hujson`. The admin
console's policy editor is locked (`settings.tf`). For an emergency edit
without `tofu`, switch the lock off in the console and make the edit, then
copy the change into `policy.hujson` and re-apply, which also turns the lock
back on.

## Invariants

These are load-bearing. Each one is also commented where it lives.

1. **`tag:container` has no grants.** german-vps answers connections (SSH
   from members, exit-node traffic) but can never open one into the tailnet
   or the advertised subnets. This is the security gate for the home↔VPS
   WireGuard site-to-site link and for closing public SSH on the VPS. The
   `tests` block in `policy.hujson` guards it on every plan. Extend the tests,
   never trim them.
2. **`tagOwners` keeps `tag:container`** (owner `autogroup:admin`). The VPS
   re-auths with `TS_AUTH_ONCE` and an OAuth key, and loses its tag
   otherwise. An untagged VPS would be a member device and inherit full
   access; the postcondition on `data.tailscale_device.german_vps` fails the
   plan if that happens.
3. **Exit nodes are switched on through subnet routes.** Removing `0.0.0.0/0`
   or `::/0` from a node's `routes` silently turns its exit node off. Both
   exit nodes are used when away from home.
4. **member → `10.0.20.1:53` must keep working.** All split DNS goes to the
   router through aionios's `10.0.20.0/24` route. A new split-horizon zone on
   the router must also be added to `dns.tf`.
5. **`tailscale_acl` replaces the whole policy on write**, with no ETag check.
   Plan, read the diff, and apply that exact plan file. Comment text is part
   of the managed content. Whitespace is not: the provider compares
   `hujson.Format`-normalised text.
6. **Tailnet SSH to german-vps is plain sshd** (`RunSSH=false`). It is the
   away-from-home admin path. To check the filter by hand, use
   `tailscale ping --icmp` or `tailscale nc`. A plain disco `tailscale ping`
   bypasses the packet filter and proves nothing.

## Credentials

The provider authenticates with an OAuth client (admin console → Settings →
Trust credentials) with the scopes **`policy_file`**, **`dns`**,
**`devices:core:read`** and **`devices:routes`**. Its ID and secret live in
the 1Password `tailscale` vault and are never written to disk. The committed
`terraform.tfvars.tpl` holds `op://` references. The tasks in `mise.toml`
resolve it with `op inject`, keep the result in a shell variable, and stream it
to tofu as `-var-file=<(...)`. If `op inject` fails, the task stops before tofu
runs. (A bare `<(op inject ...)` would hide that and give tofu an empty file.)

| Reference | Used for |
|---|---|
| `op://tailscale/tailscale-terraform/OAUTH_CLIENT_ID` | provider `oauth_client_id` |
| `op://tailscale/tailscale-terraform/OAUTH_CLIENT_SECRET` | provider `oauth_client_secret` |

The `tailscale` vault is kept separate from `infrastructure` so that a CI
service account could be granted this vault alone. Don't grant it to the
1Password Connect server, which the cluster also uses. The
`kubernetes/tailscale` item is a different credential.

`op` authenticates through the 1Password desktop app (Settings → Developer →
Integrate with 1Password CLI); the first call in each terminal asks for
approval. Running tofu by hand needs the same var file:

```sh
tofu plan -var-file=<(op inject -i terraform.tfvars.tpl)
```

Alternatively, export `TAILSCALE_OAUTH_CLIENT_ID` /
`TAILSCALE_OAUTH_CLIENT_SECRET` and pass no var file.

The secret never reaches state: provider configuration is not stored there,
and no managed resource holds a secret. Plan files *do* embed variable values,
so `.tfplan` is gitignored and `mise run apply` deletes it on exit.

## Bootstrapping a workstation

1. Install `tofu` (>= 1.12), `mise`, and the 1Password app and CLI (`op`),
   with the app's CLI integration enabled.
2. `mise trust` (once per checkout, so mise loads `mise.toml`)
3. `mise run init`
4. `mise run plan`. On a fresh checkout with no state, the import blocks in
   `imports.tf` re-adopt everything. The plan must show only imports, with no
   changes.

## Provider notes (0.30.0, source-verified)

- `tailscale_dns_nameservers` requires at least one nameserver, so it cannot
  express "no global nameservers". `tailscale_dns_configuration` can, and it
  is authoritative over the whole DNS config. The two families conflict:
  never mix them.
- `tailscale_device_subnet_routes` and `tailscale_device_key` are imported by
  node ID. The ACL and DNS configuration ignore their import id.
- Destroy is dangerous on everything here. DNS configuration destroy wipes
  all DNS. Subnet-route destroy un-approves every route, which kills both exit
  nodes and the DNS path. Hence `prevent_destroy` on every resource.
