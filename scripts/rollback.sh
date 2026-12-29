#!/bin/bash

################################################################################
# CloudLaunch Rollback Script
# 
# This script rolls back the CloudLaunch application to a previous version.
# It uses Docker Compose to restore the previous deployment state.
#
# Prerequisites:
#   - Docker and Docker Compose installed
#   - Previous deployment backup exists
#
# Usage:
#   ./scripts/rollback.sh [backup_timestamp]
#   ./scripts/rollback.sh  # Lists available backups
################################################################################

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Configuration
BACKUP_DIR="/tmp/cloudlaunch-backups"
COMPOSE_FILE="docker-compose.yml"

echo -e "${GREEN}=== CloudLaunch Rollback Script ===${NC}"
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

# Function to list available backups
list_backups() {
    print_info "Available backups:"
    
    if [ ! -d "${BACKUP_DIR}" ] || [ -z "$(ls -A ${BACKUP_DIR} 2>/dev/null)" ]; then
        print_warning "No backups found in ${BACKUP_DIR}"
        exit 1
    fi
    
    ls -lh "${BACKUP_DIR}" | grep -E "docker-compose.yml\.[0-9]" | awk '{print $9, $5, $6, $7, $8}'
}

# Function to perform rollback
perform_rollback() {
    local backup_timestamp=$1
    local backup_file="${BACKUP_DIR}/${COMPOSE_FILE}.${backup_timestamp}"
    
    print_info "Rolling back to backup: ${backup_timestamp}"
    
    # Check if backup exists
    if [ ! -f "${backup_file}" ]; then
        print_error "Backup file not found: ${backup_file}"
        exit 1
    fi
    
    # Stop current deployment
    print_info "Stopping current deployment..."
    docker-compose -f "${COMPOSE_FILE}" down
    
    # Restore backup
    print_info "Restoring backup..."
    cp "${backup_file}" "${COMPOSE_FILE}"
    
    # Start services
    print_info "Starting services from backup..."
    docker-compose -f "${COMPOSE_FILE}" up -d
    
    # Wait for services to be ready
    print_info "Waiting for services to be ready..."
    sleep 10
    
    # Verify health
    print_info "Verifying application health..."
    if curl -f -s "http://localhost:5000/health" > /dev/null 2>&1; then
        print_success "Rollback completed successfully!"
        print_info "Application is running at http://localhost:5000"
    else
        print_error "Rollback verification failed"
        print_warning "Manual intervention may be required"
        exit 1
    fi
}

# Main function
main() {
    if [ -z "$1" ]; then
        list_backups
        echo ""
        print_info "To rollback, use: ./scripts/rollback.sh <timestamp>"
        exit 0
    fi
    
    perform_rollback "$1"
}

# Run main function
main "$@"
