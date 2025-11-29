#!/bin/bash

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "${SCRIPT_DIR}/lib/common.sh"
source "${SCRIPT_DIR}/lib/logging.sh"

log_section "Phase 2: Analysis & Planning"

# Load discovery data
DISCOVERY_DIR=$(find "${SCRIPT_DIR}/../backups" -type d -name "2*" | sort -r | head -1)

if [[ ! -d "${DISCOVERY_DIR}" ]]; then
    error "No discovery data found. Run Phase 1 first."
    exit 1
fi

log_info "Using discovery data from: ${DISCOVERY_DIR}"

# Analyze projects
log_info "Analyzing project inventory..."

if [[ -f "${DISCOVERY_DIR}/all-projects.json" ]]; then
    PROJECT_COUNT=$(jq '. | length' "${DISCOVERY_DIR}/all-projects.json")
    
    # Count by lifecycle state
    ACTIVE_COUNT=$(jq '[.[] | select(.lifecycleState=="ACTIVE")] | length' "${DISCOVERY_DIR}/all-projects.json")
    DELETED_COUNT=$(jq '[.[] | select(.lifecycleState=="DELETE_REQUESTED")] | length' "${DISCOVERY_DIR}/all-projects.json")
    
    log_info "Total projects: ${PROJECT_COUNT}"
    log_info "Active projects: ${ACTIVE_COUNT}"
    log_info "Deleted projects: ${DELETED_COUNT}"
fi

# Analyze folder structure
log_info "Analyzing folder structure..."
if [[ -f "${DISCOVERY_DIR}/folders.json" ]]; then
    FOLDER_COUNT=$(jq '. | length' "${DISCOVERY_DIR}/folders.json")
    log_info "Total folders: ${FOLDER_COUNT}"
fi

# Generate analysis report
cat > "${BACKUP_DIR}/analysis-report.txt" <<REPORT
GCP Organization Analysis Report
Generated: $(date)
=====================================

Project Summary:
- Total Projects: ${PROJECT_COUNT:-0}
- Active Projects: ${ACTIVE_COUNT:-0}
- Deleted Projects: ${DELETED_COUNT:-0}

Folder Structure:
- Total Folders: ${FOLDER_COUNT:-0}

Recommendations:
1. Create seed project for Terraform automation
2. Import active projects to Terraform
3. Clean up IAM permissions
4. Apply organization policies
5. Setup monitoring and compliance checks

Next Steps:
1. Review this analysis report
2. Proceed to Phase 3: Seed Project Setup
REPORT

cat "${BACKUP_DIR}/analysis-report.txt"

log_success "Analysis phase complete!"
