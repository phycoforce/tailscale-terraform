set quiet := true
set shell := ["bash", "-euo", "pipefail", "-c"]

[private]
default:
    just --list

# Resolve a template's op:// references from 1Password to stdout
[private]
template file:
    op inject --in-file "{{ file }}"

# Initialise the module
[group('tofu')]
init:
    tofu init

# Format all HCL
[group('tofu')]
fmt:
    tofu fmt -recursive

# Validate the module
[group('tofu')]
validate:
    tofu validate

# Preview changes (also runs the policy's tests against the validate API)
[group('tofu')]
plan:
    tofu plan -var-file=<(just template terraform.tfvars.tpl)

# Plan, confirm, then apply exactly that plan
[group('tofu')]
apply:
    #!/usr/bin/env bash
    set -euo pipefail
    trap 'rm -f .tfplan' EXIT
    tofu plan -out=.tfplan -var-file=<(just template "{{ justfile_directory() }}/terraform.tfvars.tpl")
    read -rp $'\nApply this plan to the tailnet? [y/N] ' answer
    if [[ "${answer}" == "y" || "${answer}" == "Y" ]]; then
        tofu apply .tfplan
    else
        echo "aborted — nothing applied"
    fi

# Quick drift check (empty plan = healthy)
[group('tofu')]
drift:
    #!/usr/bin/env bash
    set -uo pipefail
    tofu plan -detailed-exitcode -no-color \
        -var-file=<(just template "{{ justfile_directory() }}/terraform.tfvars.tpl") >/dev/null 2>&1
    case $? in
        0) echo "tailnet: clean (no drift)" ;;
        2) echo "tailnet: DRIFT — run: just plan"; exit 1 ;;
        *) echo "tailnet: ERROR (failed test or postcondition?) — run: just plan"; exit 1 ;;
    esac

# List every resource in state
[group('tofu')]
state:
    tofu state list
