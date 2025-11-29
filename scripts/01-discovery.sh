#!/bin/bash

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "${SCRIPT_DIR}/lib/common.sh"
source "${SCRIPT_DIR}/lib/logging.sh"

log_section "Phase 1: Discovery & Assessment"

# Backup organization IAM
log_info "Backing up organization IAM policy..."
backup_org_iam

# Discover all projects
log_info "Discovering all projects..."
PROJECTS_JSON=$(get_all_projects)
PROJECT_COUNT=$(echo "${PROJECTS_JSON}" | jq '. | length')
log_info "Found ${PROJECT_COUNT} projects"

echo "${PROJECTS_JSON}" > "${BACKUP_DIR}/all-projects.json"

# Generate detailed project list
log_info "Generating detailed project inventory..."
echo "${PROJECTS_JSON}" | jq -r '
    ["PROJECT_ID","NAME","PARENT_TYPE","PARENT_ID","CREATE_TIME","LIFECYCLE"],
    (.[] | [.projectId, .name, (.parent.type // "none"), (.parent.id // "none"), .createTime, .lifecycleState])
    | @csv' > "${BACKUP_DIR}/projects-inventory.csv"

# Find project creators
log_info "Identifying users with project creation permissions..."

gcloud organizations get-iam-policy "${ORG_ID}" \
    --flatten="bindings[].members" \
    --filter="bindings.role:roles/resourcemanager.projectCreator" \
    --format="csv[no-heading](bindings.members)" \
    > "${BACKUP_DIR}/project-creators-org.csv"

CREATOR_COUNT=$(wc -l < "${BACKUP_DIR}/project-creators-org.csv" || echo "0")
log_info "Found ${CREATOR_COUNT} members with projectCreator role at org level"

# List all folders
log_info "Discovering folder structure..."
gcloud resource-manager folders list --organization="${ORG_ID}" \
    --format=json > "${BACKUP_DIR}/folders.json" 2>/dev/null || echo "[]" > "${BACKUP_DIR}/folders.json"

FOLDER_COUNT=$(jq '. | length' "${BACKUP_DIR}/folders.json")
log_info "Found ${FOLDER_COUNT} folders"

# List organization policies
log_info "Documenting organization policies..."
gcloud resource-manager org-policies list \
    --organization="${ORG_ID}" \
    --format=json > "${BACKUP_DIR}/org-policies.json" 2>/dev/null || echo "[]" > "${BACKUP_DIR}/org-policies.json"

POLICY_COUNT=$(jq '. | length' "${BACKUP_DIR}/org-policies.json")
log_info "Found ${POLICY_COUNT} organization policies"

# Generate summary report
log_info "Generating discovery summary..."

cat > "${BACKUP_DIR}/discovery-summary.txt" <<SUMMARY
GCP Organization Discovery Summary
Generated: $(date)
Organization ID: ${ORG_ID}
=====================================

Total Projects: ${PROJECT_COUNT}
Total Folders: ${FOLDER_COUNT}
Organization Policies: ${POLICY_COUNT}
Users with Project Creator Role: ${CREATOR_COUNT}

Files Generated:
- all-projects.json          : Complete project inventory
- projects-inventory.csv     : Human-readable project list
- project-creators-org.csv   : Users who can create projects
- folders.json               : Folder structure
- org-policies.json          : Active organization policies

Next Steps:
1. Review projects-inventory.csv to identify projects
2. Review project-creators-org.csv to plan permission cleanup
3. Proceed to Phase 3: Seed Project Setup
SUMMARY

cat "${BACKUP_DIR}/discovery-summary.txt"

log_success "Discovery phase complete!"
log_info "All data saved to: ${BACKUP_DIR}"
