#!/bin/bash

################################################################################
# CloudLaunch Infrastructure Cleanup Script
# 
# This script cleans up CloudLaunch resources including:
#   - Docker containers, images, and volumes
#   - Terraform state (AWS resources)
#   - Temporary files and logs
#
# Prerequisites:
#   - Docker and Docker Compose installed
#   - Terraform installed (for AWS cleanup)
#
# Usage:
#   ./scripts/cleanup.sh --local        # Clean local Docker resources only
#   ./scripts/cleanup.sh --aws          # Clean AWS resources via Terraform
#   ./scripts/cleanup.sh --all          # Clean both local and AWS resources
################################################################################

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Configuration
COMPOSE_FILE="docker-compose.yml"
TERRAFORM_DIR="terraform"

echo -e "${GREEN}=== CloudLaunch Infrastructure Cleanup Script ===${NC}"
echo ""

# Function to print colored messages
print_info() {
    echo -e "${GREEN}[INFO]${NC} $1"
}

print_warning() {
    echo -e "${YELLOW}[WARN]${NC} $1"
}

print_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

# Function to clean local Docker resources
clean_local() {
    print_info "Cleaning local Docker resources..."
    
    # Stop and remove containers
    if [ -f "${COMPOSE_FILE}" ]; then
        print_info "Stopping Docker Compose services..."
        docker-compose -f "${COMPOSE_FILE}" down --remove-orphans
    fi
    
    # Compose down above is scoped to this project; do not prune unrelated images/volumes.
    print_info "Local Docker cleanup completed"
}

# Function to clean AWS resources via Terraform
clean_aws() {
    print_warning "This will destroy ALL AWS resources created by Terraform"
    read -p "Are you sure? (yes/no): " confirm
    
    if [ "${confirm}" != "yes" ]; then
        print_info "AWS cleanup cancelled"
        return
    fi
    
    print_info "Cleaning AWS resources via Terraform..."
    
    if [ ! -d "${TERRAFORM_DIR}" ]; then
        print_error "Terraform directory not found: ${TERRAFORM_DIR}"
        exit 1
    fi
    
    cd "${TERRAFORM_DIR}"
    
    # Check if Terraform is initialized
    if [ ! -d ".terraform" ]; then
        print_warning "Terraform not initialized, running terraform init..."
        terraform init
    fi
    
    # Destroy resources
    print_info "Running terraform destroy..."
    terraform destroy
    
    # Clean up state files (optional)
    print_warning "Do you want to remove Terraform state files? (yes/no)"
    read -p "Remove state files? " remove_state
    
    if [ "${remove_state}" == "yes" ]; then
        print_info "Removing Terraform state files..."
        rm -f *.tfstate *.tfstate.backup
        rm -rf .terraform
    fi
    
    cd ..
    
    print_info "AWS cleanup completed"
}

# Function to clean temporary files
clean_temp_files() {
    print_info "Cleaning temporary files..."
    
    # Remove log files
    find . -name "*.log" -type f -delete 2>/dev/null || true
    
    # Remove Python cache
    find . -type d -name "__pycache__" -exec rm -rf {} + 2>/dev/null || true
    find . -type f -name "*.pyc" -delete 2>/dev/null || true
    
    # Remove test coverage
    rm -f .coverage 2>/dev/null || true
    rm -rf htmlcov 2>/dev/null || true
    
    # Remove backup directory
    rm -rf /tmp/cloudlaunch-backups 2>/dev/null || true
    
    print_info "Temporary files cleaned"
}

# Main function
main() {
    local clean_local=false
    local clean_aws_flag=false
    
    # Parse arguments
    case "${1:---local}" in
        --local)
            clean_local=true
            ;;
        --aws)
            clean_aws_flag=true
            ;;
        --all)
            clean_local=true
            clean_aws_flag=true
            ;;
        *)
            print_error "Invalid option: $1"
            echo "Usage: $0 [--local|--aws|--all]"
            exit 1
            ;;
    esac
    
    if [ "${clean_local}" = true ]; then
        clean_local
        clean_temp_files
    fi
    
    if [ "${clean_aws_flag}" = true ]; then
        clean_aws
    fi
    
    print_info "Cleanup completed"
}

# Run main function
main "$@"
