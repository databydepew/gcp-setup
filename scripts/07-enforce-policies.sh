#!/bin/bash

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "${SCRIPT_DIR}/lib/common.sh"
source "${SCRIPT_DIR}/lib/logging.sh"

log_section "Phase 7: Enforce Policies"

log_info "Applying organization policies..."

# Example: Require OS Login
log_info "Setting requireOsLogin policy..."
cat > /tmp/require-os-login.yaml <<EOF
constraint: constraints/compute.requireOsLogin
booleanPolicy:
  enforced: true
EOF

execute gcloud resource-manager org-policies set-policy \
    /tmp/require-os-login.yaml \
    --organization="${ORG_ID}" || true

rm -f /tmp/require-os-login.yaml

log_success "Organization policies applied!"
