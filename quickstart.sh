#!/bin/bash

echo "╔════════════════════════════════════════════════════════════╗"
echo "║   GCP Organization Cleanup - Quick Start                  ║"
echo "╚════════════════════════════════════════════════════════════╝"
echo ""

# Check prerequisites
echo "Checking prerequisites..."

if ! command -v gcloud &> /dev/null; then
    echo "❌ gcloud CLI not found"
    echo "Install from: https://cloud.google.com/sdk/docs/install"
    exit 1
fi

if ! command -v jq &> /dev/null; then
    echo "❌ jq not found"
    echo "Install with: sudo apt-get install jq (or brew install jq on Mac)"
    exit 1
fi

echo "✅ All prerequisites installed"
echo ""

# Get organization info
echo "Getting your GCP organization info..."
ORG_ID=$(gcloud organizations list --format="value(name)" --limit=1 2>/dev/null || echo "")

if [[ -z "$ORG_ID" ]]; then
    echo "❌ No organization found"
    echo "Make sure you're authenticated and have access to an organization"
    exit 1
fi

ORG_DISPLAY_NAME=$(gcloud organizations describe "$ORG_ID" --format="value(displayName)" 2>/dev/null || echo "Unknown")
BILLING_ACCOUNT=$(gcloud billing accounts list --format="value(name)" --limit=1 2>/dev/null || echo "")

echo "Organization: $ORG_DISPLAY_NAME ($ORG_ID)"
echo "Billing Account: $BILLING_ACCOUNT"
echo ""

# Update config
echo "Updating configuration..."
if [[ -f "config/config.yaml" ]]; then
    sed -i.bak "s/id: \".*\"/id: \"$ORG_ID\"/" config/config.yaml
    if [[ -n "$BILLING_ACCOUNT" ]]; then
        sed -i.bak "s/billing_account: \".*\"/billing_account: \"$BILLING_ACCOUNT\"/" config/config.yaml
    fi
    echo "✅ Configuration updated"
else
    echo "⚠️  config/config.yaml not found"
fi
echo ""

# Make scripts executable
echo "Making scripts executable..."
chmod +x orchestrate.sh
chmod +x scripts/*.sh 2>/dev/null || true
echo "✅ Scripts ready"
echo ""

# Run discovery
echo "Would you like to run the discovery phase? (Recommended for first-time setup)"
read -p "[y/N] " -n 1 -r
echo ""

if [[ $REPLY =~ ^[Yy]$ ]]; then
    echo "Running discovery phase..."
    ./orchestrate.sh --phase 1
    echo ""
    echo "✅ Discovery complete! Review the results in: backups/"
    echo ""
    echo "Next steps:"
    echo "1. Review the discovered projects and IAM policies"
    echo "2. Update config/config.yaml with your organization details"
    echo "3. Run: ./orchestrate.sh --phase 3 to create the seed project"
    echo "4. Run: ./orchestrate.sh --phase 6 to clean up IAM"
fi

echo ""
echo "For help, run: ./orchestrate.sh --help"
