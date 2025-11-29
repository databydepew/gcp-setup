#!/bin/bash

# Validation functions

# Validate GCP organization ID format
validate_org_id() {
    local org_id=$1
    if [[ ! "$org_id" =~ ^[0-9]+$ ]]; then
        echo "ERROR: Invalid organization ID format: $org_id"
        return 1
    fi
    return 0
}

# Validate billing account format
validate_billing_account() {
    local billing_account=$1
    if [[ ! "$billing_account" =~ ^[A-Z0-9]{6}-[A-Z0-9]{6}-[A-Z0-9]{6}$ ]]; then
        echo "ERROR: Invalid billing account format: $billing_account"
        return 1
    fi
    return 0
}

# Validate project ID format
validate_project_id() {
    local project_id=$1
    if [[ ! "$project_id" =~ ^[a-z][a-z0-9-]{5,29}$ ]]; then
        echo "ERROR: Invalid project ID format: $project_id"
        echo "Must be 6-30 characters, start with lowercase letter, contain only lowercase letters, digits, and hyphens"
        return 1
    fi
    return 0
}

# Export functions
export -f validate_org_id
export -f validate_billing_account
export -f validate_project_id
