#!/bin/bash

# Common functions used across all scripts

# Color codes
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Load configuration from YAML
load_config() {
    local config_file=$1
    
    if command -v yq &> /dev/null; then
        # Use yq if available
        export GCP_ORG_ID=$(yq e '.organization.id' "$config_file")
        export GCP_BILLING_ACCOUNT=$(yq e '.organization.billing_account' "$config_file")
        export SEED_PROJECT_PREFIX=$(yq e '.seed_project.prefix' "$config_file")
        export TF_STATE_BUCKET_PREFIX=$(yq e '.terraform.state_bucket_prefix' "$config_file")
    else
        # Fallback to grep/sed
        export GCP_ORG_ID=$(grep 'id:' "$config_file" | head -1 | awk '{print $2}' | tr -d '"' | tr -d "'")
        export GCP_BILLING_ACCOUNT=$(grep 'billing_account:' "$config_file" | head -1 | awk '{print $2}' | tr -d '"' | tr -d "'")
        export SEED_PROJECT_PREFIX=$(grep 'prefix:' "$config_file" | head -1 | awk '{print $2}' | tr -d '"' | tr -d "'")
        export TF_STATE_BUCKET_PREFIX=$(grep 'state_bucket_prefix:' "$config_file" | head -1 | awk '{print $2}' | tr -d '"' | tr -d "'")
    fi
}

# Validate prerequisites
validate_prerequisites() {
    echo "Validating prerequisites..."
    
    # Check gcloud
    if ! command -v gcloud &> /dev/null; then
        echo "ERROR: gcloud CLI not found. Please install Google Cloud SDK."
        exit 1
    fi
    
    # Check authentication
    if ! gcloud auth list --filter=status:ACTIVE --format="value(account)" &> /dev/null; then
        echo "ERROR: Not authenticated with gcloud. Run: gcloud auth login"
        exit 1
    fi
    
    # Check jq
    if ! command -v jq &> /dev/null; then
        echo "ERROR: jq not found. Please install jq for JSON processing."
        exit 1
    fi
    
    # Check terraform
    if ! command -v terraform &> /dev/null; then
        echo "⚠️  Terraform not found. Some features may not work."
    fi
    
    # Validate organization access
    if ! gcloud organizations describe "${GCP_ORG_ID}" &> /dev/null; then
        echo "ERROR: Cannot access organization ${GCP_ORG_ID}"
        exit 1
    fi
    
    echo "✅ Prerequisites validated"
}

# Confirmation prompt
confirm() {
    local prompt="$1"
    local response
    
    if [[ "${AUTO_APPROVE:-false}" == "true" ]]; then
        return 0
    fi
    
    while true; do
        read -r -p "${prompt} [y/N] " response
        case "$response" in
            [yY][eE][sS]|[yY]) 
                return 0
                ;;
            [nN][oO]|[nN]|"")
                return 1
                ;;
            *)
                echo "Please answer yes or no."
                ;;
        esac
    done
}

# Execute command with dry-run support
execute() {
    local cmd="$*"
    
    if [[ "${DRY_RUN:-false}" == "true" ]]; then
        echo "[DRY-RUN] Would execute: ${cmd}"
        return 0
    else
        echo "Executing: ${cmd}"
        eval "${cmd}"
    fi
}

# Backup file or command output
backup_data() {
    local name=$1
    local data=$2
    local backup_file="${BACKUP_DIR}/${name}.json"
    
    mkdir -p "$(dirname "${backup_file}")"
    echo "${data}" > "${backup_file}"
    echo "Backed up to: ${backup_file}"
}

# Export organization IAM policy
backup_org_iam() {
    echo "Backing up organization IAM policy..."
    
    gcloud organizations get-iam-policy "${ORG_ID}" \
        --format=json > "${BACKUP_DIR}/org-iam-policy.json"
    
    echo "✅ Organization IAM policy backed up"
}

# Get all projects
get_all_projects() {
    gcloud projects list \
        --filter="parent.id=${ORG_ID} OR parent.type=organization" \
        --format=json
}

# Get project age in days
get_project_age_days() {
    local project_id=$1
    local create_time
    
    create_time=$(gcloud projects describe "${project_id}" \
        --format="value(createTime)" 2>/dev/null || echo "")
    
    if [[ -n "${create_time}" ]]; then
        local create_epoch
        create_epoch=$(date -d "${create_time}" +%s 2>/dev/null || echo "0")
        local now_epoch
        now_epoch=$(date +%s)
        local age_seconds=$((now_epoch - create_epoch))
        echo $((age_seconds / 86400))
    else
        echo "unknown"
    fi
}

# Check if project is active (has activity in last N days)
is_project_active() {
    local project_id=$1
    local days=${2:-90}
    
    local cutoff_date
    cutoff_date=$(date -d "${days} days ago" --iso-8601 2>/dev/null || date -v-${days}d +%Y-%m-%d)
    
    local activity_count
    activity_count=$(gcloud logging read \
        "timestamp>=\"${cutoff_date}\"" \
        --project="${project_id}" \
        --limit=1 \
        --format="value(timestamp)" 2>/dev/null | wc -l)
    
    [[ ${activity_count} -gt 0 ]]
}

# Send notification
send_notification() {
    local subject=$1
    local message=$2
    local priority=${3:-"normal"}
    
    echo "Notification: ${subject}"
    
    # Example: Send to Slack
    if [[ -n "${SLACK_WEBHOOK_URL:-}" ]]; then
        curl -X POST "${SLACK_WEBHOOK_URL}" \
            -H 'Content-Type: application/json' \
            -d "{\"text\":\"${subject}\n${message}\"}" \
            2>/dev/null || true
    fi
}

# Retry command with exponential backoff
retry() {
    local max_attempts=${1}
    shift
    local cmd=("$@")
    local attempt=0
    local sleep_time=1
    
    until "${cmd[@]}" ; do
        attempt=$((attempt + 1))
        if [[ ${attempt} -ge ${max_attempts} ]]; then
            echo "ERROR: Command failed after ${max_attempts} attempts: ${cmd[*]}"
            return 1
        fi
        echo "⚠️  Command failed (attempt ${attempt}/${max_attempts}). Retrying in ${sleep_time}s..."
        sleep ${sleep_time}
        sleep_time=$((sleep_time * 2))
    done
    
    return 0
}

# Rate limit helper
rate_limit() {
    local requests_per_minute=${1:-60}
    local sleep_time=$((60 / requests_per_minute))
    sleep ${sleep_time}
}

# Export functions
export -f load_config
export -f validate_prerequisites
export -f confirm
export -f execute
export -f backup_data
export -f backup_org_iam
export -f get_all_projects
export -f get_project_age_days
export -f is_project_active
export -f send_notification
export -f retry
export -f rate_limit
