# GCP Organization Cleanup Automation

Complete automation suite for cleaning up and securing a GCP organization with Terraform-only project creation.

## Overview

This automation helps you:
- Discover existing resources (projects, IAM, policies)
- Setup a seed project for Terraform automation
- Restrict project creation to Terraform service accounts only
- Clean up excessive IAM permissions
- Apply organization policies
- Setup monitoring and compliance

## Quick Start

```bash
# 1. Configure your organization
vim config/config.yaml
# Update organization.id and organization.billing_account

# 2. Run quick start
./quickstart.sh

# 3. Or run phases manually
./orchestrate.sh --phase 1    # Discovery
./orchestrate.sh --phase 3    # Seed Project
./orchestrate.sh --phase 6    # IAM Cleanup
./orchestrate.sh --phase 7    # Enforce Policies
```

## Prerequisites

- `gcloud` CLI installed and authenticated
- `jq` for JSON processing
- `terraform` (optional, for Phase 4)
- Organization Admin access

## Project Structure

```
gcp-org-automation/
├── orchestrate.sh              # Main orchestration script
├── quickstart.sh               # Quick start helper
├── config/
│   └── config.yaml            # Configuration file
├── scripts/
│   ├── 01-discovery.sh        # Discovery phase
│   ├── 02-analysis.sh         # Analysis phase
│   ├── 03-seed-project.sh     # Seed project setup
│   ├── 04-import-terraform.sh # Import to Terraform
│   ├── 05-cleanup-projects.sh # Project cleanup
│   ├── 06-cleanup-iam.sh      # IAM cleanup
│   ├── 07-enforce-policies.sh # Apply org policies
│   ├── 08-monitoring.sh       # Setup monitoring
│   ├── 99-rollback.sh         # Emergency rollback
│   └── lib/
│       ├── common.sh          # Common functions
│       ├── logging.sh         # Logging utilities
│       └── validation.sh      # Validation functions
├── backups/                   # Generated backups
└── logs/                      # Execution logs
```

## Phases

### Phase 1: Discovery
Discovers all existing resources:
- Projects and their configurations
- IAM bindings and permissions
- Folder structure
- Organization policies
- Service accounts

### Phase 2: Analysis
Analyzes the discovered data:
- Categorizes projects
- Identifies inactive resources
- Generates recommendations

### Phase 3: Seed Project Setup
Creates the Terraform seed project:
- Creates seed project
- Creates Terraform service account
- Sets up state storage bucket
- Grants necessary permissions

### Phase 4: Import to Terraform
Imports existing resources to Terraform (placeholder)

### Phase 5: Project Cleanup
Cleans up inactive/unused projects (placeholder)

### Phase 6: IAM Cleanup
Removes excessive IAM permissions:
- Removes projectCreator from users
- Keeps only Terraform SA with creation rights
- Audits for excessive permissions

### Phase 7: Enforce Policies
Applies organization policies:
- Require OS Login
- Disable service account key creation
- Other security policies

### Phase 8: Monitoring
Sets up monitoring and alerting (placeholder)

## Usage Examples

### Run All Phases
```bash
./orchestrate.sh --phase all
```

### Run Specific Phase
```bash
./orchestrate.sh --phase 3
```

### Dry Run Mode
```bash
./orchestrate.sh --dry-run --phase all
```

### Auto-Approve (No Prompts)
```bash
./orchestrate.sh --auto-approve --phase 6
```

### Custom Config File
```bash
./orchestrate.sh --config my-config.yaml --phase 1
```

## Configuration

Edit `config/config.yaml`:

```yaml
organization:
  id: "123456789012"              # Your org ID
  billing_account: "ABCDEF-..."   # Your billing account
  domain: "example.com"

seed_project:
  prefix: "seed"
  location: "us-central1"

cleanup:
  inactive_days: 90
  grace_period: 14
  dry_run: false
```

## Safety Features

- **Dry-run mode**: Test without making changes
- **Confirmation prompts**: Manual approval for critical actions
- **Automatic backups**: IAM policies backed up before changes
- **Rollback script**: Emergency restore capability
- **Comprehensive logging**: All actions logged

## Emergency Rollback

If something goes wrong:

```bash
./scripts/99-rollback.sh
```

This will restore:
- Organization IAM policy
- Previous state from backups

## Output Files

All outputs saved to `backups/[timestamp]/`:
- `org-iam-policy.json` - Organization IAM backup
- `all-projects.json` - Complete project inventory
- `projects-inventory.csv` - Human-readable project list
- `project-creators-org.csv` - Users with creation rights
- `folders.json` - Folder structure
- `org-policies.json` - Organization policies
- `seed-project-config.sh` - Seed project configuration

## Common Issues

### Authentication Error
```bash
gcloud auth login
gcloud auth application-default login
```

### No Organization Access
Ensure you have `roles/resourcemanager.organizationAdmin`

### Permission Denied
Verify you have the required permissions in the organization

## Best Practices

1. **Start with Discovery**: Run Phase 1 to understand current state
2. **Review Before Acting**: Check discovery output before cleanup
3. **Use Dry-Run**: Test with `--dry-run` first
4. **Backup Everything**: Don't skip backups
5. **Test Incrementally**: Run phases one at a time
6. **Monitor Changes**: Review logs after each phase

## Support

For issues or questions:
1. Check logs in `logs/` directory
2. Review backups in `backups/` directory
3. Run with `--dry-run` to test
4. Use rollback script if needed

## License

MIT License - feel free to modify and use
