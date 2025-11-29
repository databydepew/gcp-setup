#!/bin/bash

################################################################################
# GCP Organization Cleanup Orchestration Script
# 
# This script orchestrates the entire cleanup process with safety checks,
# dry-run mode, and rollback capabilities.
#
# Usage:
#   ./orchestrate.sh [options]
#
# Options:
#   --phase <number>      Run specific phase (1-8)
#   --dry-run             Run in dry-run mode (no changes)
#   --auto-approve        Skip confirmation prompts
#   --skip-backup         Skip backup steps (not recommended)
#   --config <file>       Use custom config file
#   --help                Show this help message
################################################################################

set -euo pipefail

# Source common libraries
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "${SCRIPT_DIR}/scripts/lib/common.sh"
source "${SCRIPT_DIR}/scripts/lib/logging.sh"
source "${SCRIPT_DIR}/scripts/lib/validation.sh"

# Default configuration
CONFIG_FILE="${SCRIPT_DIR}/config/config.yaml"
DRY_RUN=false
AUTO_APPROVE=false
SKIP_BACKUP=false
PHASE="all"
LOG_DIR="${SCRIPT_DIR}/logs"
BACKUP_DIR="${SCRIPT_DIR}/backups/$(date +%Y%m%d-%H%M%S)"

# Parse command line arguments
parse_args() {
    while [[ $# -gt 0 ]]; do
        case $1 in
            --phase)
                PHASE="$2"
                shift 2
                ;;
            --dry-run)
                DRY_RUN=true
                shift
                ;;
            --auto-approve)
                AUTO_APPROVE=true
                shift
                ;;
            --skip-backup)
                SKIP_BACKUP=true
                shift
                ;;
            --config)
                CONFIG_FILE="$2"
                shift 2
                ;;
            --help)
                show_help
                exit 0
                ;;
            *)
                echo "Unknown option: $1"
                show_help
                exit 1
                ;;
        esac
    done
}

show_help() {
    grep '^#' "$0" | grep -v '#!/bin/bash' | sed 's/^# //'
}

# Initialize
initialize() {
    echo "Initializing GCP Organization Cleanup Automation"
    
    # Create directories
    mkdir -p "${LOG_DIR}" "${BACKUP_DIR}"
    
    # Load configuration
    if [[ ! -f "${CONFIG_FILE}" ]]; then
        echo "ERROR: Configuration file not found: ${CONFIG_FILE}"
        exit 1
    fi
    
    echo "Loading configuration from: ${CONFIG_FILE}"
    load_config "${CONFIG_FILE}"
    
    # Validate prerequisites
    validate_prerequisites
    
    # Set environment variables
    export ORG_ID="${GCP_ORG_ID}"
    export BILLING_ACCOUNT_ID="${GCP_BILLING_ACCOUNT}"
    export DRY_RUN="${DRY_RUN}"
    export BACKUP_DIR="${BACKUP_DIR}"
    
    echo "Organization ID: ${ORG_ID}"
    echo "Billing Account: ${BILLING_ACCOUNT_ID}"
    echo "Backup Directory: ${BACKUP_DIR}"
    
    if [[ "${DRY_RUN}" == "true" ]]; then
        echo "⚠️  Running in DRY-RUN mode - no changes will be made"
    fi
}

# Run phase
run_phase() {
    local phase=$1
    local script_name=$2
    local description=$3
    
    echo ""
    echo "════════════════════════════════════════════════════════"
    echo "  Phase ${phase}: ${description}"
    echo "════════════════════════════════════════════════════════"
    echo ""
    
    if [[ "${AUTO_APPROVE}" == "false" ]]; then
        read -p "Proceed with Phase ${phase}: ${description}? [y/N] " -n 1 -r
        echo ""
        if [[ ! $REPLY =~ ^[Yy]$ ]]; then
            echo "Phase ${phase} skipped by user"
            return 0
        fi
    fi
    
    local script_path="${SCRIPT_DIR}/scripts/${script_name}"
    
    if [[ ! -f "${script_path}" ]]; then
        echo "ERROR: Script not found: ${script_path}"
        return 1
    fi
    
    echo "Executing: ${script_path}"
    
    # Run script with timeout
    if timeout 3600 bash "${script_path}"; then
        echo "✅ Phase ${phase} completed successfully"
        return 0
    else
        echo "❌ Phase ${phase} failed"
        return 1
    fi
}

# Main execution
main() {
    parse_args "$@"
    initialize
    
    echo ""
    echo "╔═══════════════════════════════════════════════════════╗"
    echo "║  GCP Organization Cleanup Automation                  ║"
    echo "╚═══════════════════════════════════════════════════════╝"
    echo ""
    
    # Phase selection
    case "${PHASE}" in
        1|discovery)
            run_phase 1 "01-discovery.sh" "Discovery & Assessment"
            ;;
        2|analysis)
            run_phase 2 "02-analysis.sh" "Analysis & Planning"
            ;;
        3|seed)
            run_phase 3 "03-seed-project.sh" "Seed Project Setup"
            ;;
        4|import)
            run_phase 4 "04-import-terraform.sh" "Import to Terraform"
            ;;
        5|cleanup-projects)
            run_phase 5 "05-cleanup-projects.sh" "Project Cleanup"
            ;;
        6|cleanup-iam)
            run_phase 6 "06-cleanup-iam.sh" "IAM Cleanup"
            ;;
        7|enforce)
            run_phase 7 "07-enforce-policies.sh" "Enforce Policies"
            ;;
        8|monitoring)
            run_phase 8 "08-monitoring.sh" "Setup Monitoring"
            ;;
        all)
            echo "Running all phases sequentially"
            
            run_phase 1 "01-discovery.sh" "Discovery & Assessment" || exit 1
            run_phase 2 "02-analysis.sh" "Analysis & Planning" || exit 1
            run_phase 3 "03-seed-project.sh" "Seed Project Setup" || exit 1
            run_phase 4 "04-import-terraform.sh" "Import to Terraform" || exit 1
            run_phase 5 "05-cleanup-projects.sh" "Project Cleanup" || exit 1
            run_phase 6 "06-cleanup-iam.sh" "IAM Cleanup" || exit 1
            run_phase 7 "07-enforce-policies.sh" "Enforce Policies" || exit 1
            run_phase 8 "08-monitoring.sh" "Setup Monitoring" || exit 1
            ;;
        *)
            echo "ERROR: Invalid phase: ${PHASE}"
            show_help
            exit 1
            ;;
    esac
    
    echo ""
    echo "✅ Orchestration completed successfully!"
    echo "📁 Logs saved to: ${LOG_DIR}"
    echo "💾 Backups saved to: ${BACKUP_DIR}"
}

# Trap errors
trap 'echo "ERROR: Script failed at line $LINENO"' ERR

# Run main
main "$@"
