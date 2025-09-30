#!/bin/bash
# migrate-to-terragrunt.sh
# Migrate existing Terraform state to Terragrunt management

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ORIGINAL_DIR="/Users/rupindersingh/terraform_modules/vpc@0.0.1/examples/flexible-elb-cluster"

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

log_info() { echo -e "${BLUE}[INFO]${NC} $1"; }
log_success() { echo -e "${GREEN}[SUCCESS]${NC} $1"; }
log_warning() { echo -e "${YELLOW}[WARNING]${NC} $1"; }
log_error() { echo -e "${RED}[ERROR]${NC} $1"; }

# Check if Terragrunt is installed
check_terragrunt() {
    if ! command -v terragrunt &> /dev/null; then
        log_error "Terragrunt is not installed"
        log_info "Install with: brew install terragrunt"
        exit 1
    fi
    
    log_success "Terragrunt found: $(terragrunt --version)"
}

# Setup local state directories
setup_local_state() {
    log_info "Setting up local state directories..."
    
    # Create state directories for each environment
    local environments=("dev" "staging" "prod")
    
    for env in "${environments[@]}"; do
        local env_dir="$SCRIPT_DIR/environments/$env"
        
        # Create directories if they don't exist
        mkdir -p "$env_dir/vpc"
        mkdir -p "$env_dir/flexible-elb-cluster"
        
        log_info "Created state directories for $env environment"
    done
    
    log_success "Local state directories ready"
}

# Backup existing state
backup_existing_state() {
    log_info "Backing up existing Terraform state..."
    
    if [[ -f "$ORIGINAL_DIR/terraform.tfstate" ]]; then
        cp "$ORIGINAL_DIR/terraform.tfstate" "$ORIGINAL_DIR/terraform.tfstate.backup.$(date +%Y%m%d_%H%M%S)"
        log_success "State file backed up"
    else
        log_warning "No existing state file found"
    fi
}

# Copy state to Terragrunt location
migrate_state_file() {
    log_info "Migrating state to Terragrunt location..."
    
    local terragrunt_dir="$SCRIPT_DIR/environments/dev/flexible-elb-cluster"
    
    # Copy existing state if it exists
    if [[ -f "$ORIGINAL_DIR/terraform.tfstate" ]]; then
        log_info "Copying existing state file to Terragrunt directory..."
        cp "$ORIGINAL_DIR/terraform.tfstate" "$terragrunt_dir/terraform.tfstate"
        
        # Also copy any backup files
        if [[ -f "$ORIGINAL_DIR/terraform.tfstate.backup" ]]; then
            cp "$ORIGINAL_DIR/terraform.tfstate.backup" "$terragrunt_dir/terraform.tfstate.backup"
        fi
        
        log_success "State files copied to Terragrunt directory"
    else
        log_info "No existing state to migrate - starting fresh"
    fi
    
    # Initialize Terragrunt with local backend
    cd "$terragrunt_dir"
    terragrunt init
    
    log_success "Terragrunt initialized with local state"
}

# Validate Terragrunt configuration
validate_terragrunt() {
    log_info "Validating Terragrunt configuration..."
    
    cd "$SCRIPT_DIR/environments/dev/vpc"
    terragrunt validate
    
    cd "$SCRIPT_DIR/environments/dev/flexible-elb-cluster"  
    terragrunt validate
    
    log_success "Terragrunt configuration validated"
}

# Plan with Terragrunt
plan_with_terragrunt() {
    log_info "Planning with Terragrunt..."
    
    # Plan VPC first
    cd "$SCRIPT_DIR/environments/dev/vpc"
    log_info "Planning VPC..."
    terragrunt plan
    
    # Plan EKS cluster
    cd "$SCRIPT_DIR/environments/dev/flexible-elb-cluster"
    log_info "Planning flexible ELB cluster..."
    terragrunt plan
    
    log_success "Terragrunt planning completed"
}

# Apply with Terragrunt
apply_with_terragrunt() {
    log_info "Applying with Terragrunt..."
    
    local confirmation
    read -p "Are you ready to apply the Terragrunt configuration? (y/N): " confirmation
    
    if [[ ! "$confirmation" =~ ^[Yy]$ ]]; then
        log_warning "Apply cancelled by user"
        return 0
    fi
    
    # Apply VPC first
    cd "$SCRIPT_DIR/environments/dev/vpc"
    log_info "Applying VPC..."
    terragrunt apply -auto-approve
    
    # Apply EKS cluster
    cd "$SCRIPT_DIR/environments/dev/flexible-elb-cluster"
    log_info "Applying flexible ELB cluster..."
    terragrunt apply -auto-approve
    
    log_success "Terragrunt apply completed"
}

# Show Terragrunt commands
show_commands() {
    cat << 'EOF'
## 🚀 Terragrunt Commands for Your Infrastructure

### Basic Operations
```bash
cd terragrunt-infrastructure/environments/dev

# Plan all modules
terragrunt run-all plan

# Apply all modules
terragrunt run-all apply

# Destroy all modules
terragrunt run-all destroy
```

### Individual Module Operations
```bash
# VPC operations
cd vpc/
terragrunt plan
terragrunt apply
terragrunt destroy

# EKS cluster operations  
cd flexible-elb-cluster/
terragrunt plan
terragrunt apply
terragrunt destroy
```

### Migration Operations
```bash
cd flexible-elb-cluster/

# Test NLB setup
terragrunt apply -var="enable_nlb_testing=true"
./test-nlb-setup.sh full-test

# Start with IPv4 cluster
terragrunt apply -var="migration_active_target=ipv4" -var="migration_tls_mode=nlb"

# Test IPv6 cluster on alternative port
terragrunt apply -var="enable_migration_testing=true"

# Migrate to IPv6 cluster
terragrunt apply -var="migration_active_target=ipv6" -var="migration_tls_mode=ingress"

# Rollback if needed
terragrunt apply -var="migration_active_target=ipv4" -var="migration_tls_mode=nlb"
```

### State Management (Local Files)
```bash
# Show state
terragrunt state list

# Import existing resources
terragrunt import aws_lb.existing your-existing-nlb-arn

# Move state between modules
terragrunt state mv source destination

# State files location
# environments/dev/vpc/terraform.tfstate
# environments/dev/flexible-elb-cluster/terraform.tfstate
```

### Debugging
```bash
# Show configuration
terragrunt show-config

# Validate configuration
terragrunt validate

# Show outputs
terragrunt output
```
EOF
}

# Main execution
main() {
    case "${1:-help}" in
        "check")
            check_terragrunt
            ;;
        "setup")
            setup_local_state
            ;;
        "backup")
            backup_existing_state
            ;;
        "migrate")
            migrate_state_file
            ;;
        "validate")
            validate_terragrunt
            ;;
        "plan")
            plan_with_terragrunt
            ;;
        "apply")
            apply_with_terragrunt
            ;;
        "commands")
            show_commands
            ;;
        "full-migration")
            check_terragrunt
            setup_local_state
            backup_existing_state
            migrate_state_file
            validate_terragrunt
            plan_with_terragrunt
            apply_with_terragrunt
            show_commands
            ;;
        *)
            echo "Usage: $0 {check|setup|backup|migrate|validate|plan|apply|commands|full-migration}"
            echo ""
            echo "Migration Steps:"
            echo "  check          - Check if Terragrunt is installed"
            echo "  setup          - Setup local state directories"
            echo "  backup         - Backup existing Terraform state"
            echo "  migrate        - Migrate state to Terragrunt local backend"
            echo "  validate       - Validate Terragrunt configuration"
            echo "  plan           - Plan with Terragrunt"
            echo "  apply          - Apply with Terragrunt"
            echo "  commands       - Show useful Terragrunt commands"
            echo "  full-migration - Run complete migration process"
            echo ""
            echo "Quick Start:"
            echo "  $0 full-migration  # Complete migration to Terragrunt"
            exit 1
            ;;
    esac
}

main "$@"
