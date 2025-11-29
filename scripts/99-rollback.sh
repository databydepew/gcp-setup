#!/bin/bash

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "${SCRIPT_DIR}/lib/common.sh"
source "${SCRIPT_DIR}/lib/logging.sh"

log_section "EMERGENCY ROLLBACK"

log_warn "⚠️  This will restore the organization to a previous state"
log_warn "⚠️  Use only in case of critical issues"

# Find latest backup
LATEST_BACKUP=$(find "${SCRIPT_DIR}/../backups" -type d -name "2*" | sort -r | head -1)

if [[ ! -d "${LATEST_BACKUP}" ]]; then
    error "No backup found to restore from"
    exit 1
fi

log_info "Latest backup: ${LATEST_BACKUP}"

if [[ -f "${LATEST_BACKUP}/org-iam-policy.json" ]]; then
    confirm "Restore organization IAM policy from backup?" || exit 0
    
    log_info "Restoring organization IAM policy..."
    execute gcloud organizations set-iam-policy "${ORG_ID}" \
        "${LATEST_BACKUP}/org-iam-policy.json"
    
    log_success "IAM policy restored"
else
    log_warn "No IAM policy backup found"
fi

log_success "Rollback complete!"
