#!/bin/bash

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "${SCRIPT_DIR}/lib/common.sh"
source "${SCRIPT_DIR}/lib/logging.sh"

log_section "Phase 6: IAM Cleanup"

# Find latest backup directory
LATEST_BACKUP=$(find "${SCRIPT_DIR}/../backups" -type d -name "2*" | sort -r | head -1)

# Load Terraform SA email from seed config
if [[ -f "${LATEST_BACKUP}/seed-project-config.sh" ]]; then
    source "${LATEST_BACKUP}/seed-project-config.sh"
    log_info "Terraform Service Account: ${TF_SA_EMAIL}"
else
    log_warn "Seed project config not found. Run Phase 3 first."
    TF_SA_EMAIL="terraform-org-admin@seed-project.iam.gserviceaccount.com"
fi

# Backup current IAM policy
log_info "Backing up current IAM policy..."
backup_org_iam

# Get all members with projectCreator role
log_info "Finding members with projectCreator role..."

MEMBERS_TO_REMOVE=$(gcloud organizations get-iam-policy "${ORG_ID}" \
    --flatten="bindings[].members" \
    --filter="bindings.role:roles/resourcemanager.projectCreator" \
    --format="value(bindings.members)" | \
    grep -v "${TF_SA_EMAIL}" || true)

if [[ -z "${MEMBERS_TO_REMOVE}" ]]; then
    log_info "No members to remove (only Terraform SA has projectCreator)"
else
    log_warn "Found members with projectCreator role:"
    echo "${MEMBERS_TO_REMOVE}"
    
    confirm "Remove projectCreator role from these members?" || {
        log_warn "IAM cleanup skipped by user"
        exit 0
    }
    
    # Remove projectCreator from each member
    echo "${MEMBERS_TO_REMOVE}" | while read -r member; do
        log_info "Removing projectCreator from: ${member}"
        
        execute gcloud organizations remove-iam-policy-binding "${ORG_ID}" \
            --member="${member}" \
            --role="roles/resourcemanager.projectCreator"
        
        rate_limit 10
    done
    
    log_success "Removed projectCreator from organization level"
fi

log_success "IAM cleanup complete!"
