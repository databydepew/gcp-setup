#!/bin/bash

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "${SCRIPT_DIR}/lib/common.sh"
source "${SCRIPT_DIR}/lib/logging.sh"

log_section "Phase 3: Seed Project Setup"

# Generate unique seed project ID
SEED_PROJECT_ID="${SEED_PROJECT_PREFIX:-seed}-terraform-$(date +%s | tail -c 6)"
TF_STATE_BUCKET="${SEED_PROJECT_ID}-tfstate"
TF_SA_NAME="terraform-org-admin"

log_info "Seed Project ID: ${SEED_PROJECT_ID}"
log_info "State Bucket: ${TF_STATE_BUCKET}"

# Check if seed project already exists
if gcloud projects describe "${SEED_PROJECT_ID}" &>/dev/null; then
    log_warn "Seed project ${SEED_PROJECT_ID} already exists"
    confirm "Use existing seed project?" || exit 1
    EXISTING_SEED=true
else
    EXISTING_SEED=false
fi

# Create seed project
if [[ "${EXISTING_SEED}" == "false" ]]; then
    log_info "Creating seed project..."
    
    execute gcloud projects create "${SEED_PROJECT_ID}" \
        --organization="${ORG_ID}" \
        --name="Terraform Seed Project" \
        --labels=managed-by=terraform,environment=infrastructure
    
    log_success "Seed project created"
    
    # Link billing
    log_info "Linking billing account..."
    execute gcloud billing projects link "${SEED_PROJECT_ID}" \
        --billing-account="${BILLING_ACCOUNT_ID}"
    
    log_success "Billing account linked"
fi

# Enable required APIs
log_info "Enabling required APIs..."

REQUIRED_APIS=(
    "cloudresourcemanager.googleapis.com"
    "cloudbilling.googleapis.com"
    "iam.googleapis.com"
    "serviceusage.googleapis.com"
    "storage-api.googleapis.com"
    "compute.googleapis.com"
)

for api in "${REQUIRED_APIS[@]}"; do
    log_info "Enabling: ${api}"
    execute gcloud services enable "${api}" --project="${SEED_PROJECT_ID}"
done

log_success "APIs enabled"

# Create Terraform service account
TF_SA_EMAIL="${TF_SA_NAME}@${SEED_PROJECT_ID}.iam.gserviceaccount.com"

if gcloud iam service-accounts describe "${TF_SA_EMAIL}" --project="${SEED_PROJECT_ID}" &>/dev/null; then
    log_warn "Terraform service account already exists: ${TF_SA_EMAIL}"
else
    log_info "Creating Terraform service account..."
    
    execute gcloud iam service-accounts create "${TF_SA_NAME}" \
        --display-name="Terraform Organization Administrator" \
        --description="Service account for Terraform to manage GCP organization" \
        --project="${SEED_PROJECT_ID}"
    
    log_success "Service account created: ${TF_SA_EMAIL}"
fi

# Grant organization-level permissions
log_info "Granting organization-level permissions to Terraform SA..."

REQUIRED_ORG_ROLES=(
    "roles/resourcemanager.organizationAdmin"
    "roles/resourcemanager.projectCreator"
    "roles/resourcemanager.projectDeleter"
    "roles/resourcemanager.folderAdmin"
)

for role in "${REQUIRED_ORG_ROLES[@]}"; do
    log_info "Granting ${role}..."
    execute gcloud organizations add-iam-policy-binding "${ORG_ID}" \
        --member="serviceAccount:${TF_SA_EMAIL}" \
        --role="${role}" \
        --condition=None
done

# Grant billing permissions
log_info "Granting billing permissions..."
execute gcloud billing accounts add-iam-policy-binding "${BILLING_ACCOUNT_ID}" \
    --member="serviceAccount:${TF_SA_EMAIL}" \
    --role="roles/billing.user"

log_success "Permissions granted"

# Create service account key
KEY_FILE="${BACKUP_DIR}/terraform-sa-key.json"

if [[ ! -f "${KEY_FILE}" ]]; then
    log_info "Creating service account key..."
    
    if [[ "${DRY_RUN:-false}" == "false" ]]; then
        gcloud iam service-accounts keys create "${KEY_FILE}" \
            --iam-account="${TF_SA_EMAIL}"
        
        log_success "Service account key created: ${KEY_FILE}"
        log_warn "⚠️  IMPORTANT: Secure this key file immediately!"
    else
        log_info "[DRY-RUN] Would create service account key"
    fi
else
    log_info "Service account key already exists: ${KEY_FILE}"
fi

# Create state storage bucket
if gsutil ls "gs://${TF_STATE_BUCKET}" &>/dev/null; then
    log_warn "State bucket already exists: ${TF_STATE_BUCKET}"
else
    log_info "Creating Terraform state bucket..."
    
    execute gsutil mb \
        -p "${SEED_PROJECT_ID}" \
        -l us-central1 \
        -c STANDARD \
        "gs://${TF_STATE_BUCKET}"
    
    log_success "Bucket created: ${TF_STATE_BUCKET}"
    
    # Enable versioning
    log_info "Enabling versioning..."
    execute gsutil versioning set on "gs://${TF_STATE_BUCKET}"
    
    # Grant Terraform SA access
    log_info "Granting Terraform SA access to bucket..."
    execute gsutil iam ch \
        "serviceAccount:${TF_SA_EMAIL}:roles/storage.objectAdmin" \
        "gs://${TF_STATE_BUCKET}"
    
    log_success "Bucket configured"
fi

# Generate configuration file
CONFIG_OUTPUT="${BACKUP_DIR}/seed-project-config.sh"

cat > "${CONFIG_OUTPUT}" <<CONFIG
# Seed Project Configuration
# Generated: $(date)

export SEED_PROJECT_ID="${SEED_PROJECT_ID}"
export TF_SA_EMAIL="${TF_SA_EMAIL}"
export TF_STATE_BUCKET="${TF_STATE_BUCKET}"
export TF_SA_KEY_FILE="${KEY_FILE}"
export GOOGLE_APPLICATION_CREDENTIALS="${KEY_FILE}"
CONFIG

log_info "Configuration saved to: ${CONFIG_OUTPUT}"

# Summary
log_section "Seed Project Setup Summary"

cat <<SUMMARY
✅ Seed Project Created: ${SEED_PROJECT_ID}
✅ Terraform Service Account: ${TF_SA_EMAIL}
✅ State Bucket: gs://${TF_STATE_BUCKET}
✅ Service Account Key: ${KEY_FILE}

Next Steps:
1. Secure the service account key in a secrets manager
2. Source the config: source ${CONFIG_OUTPUT}
3. Proceed to Phase 6: IAM Cleanup
SUMMARY

log_success "Seed project setup complete!"
