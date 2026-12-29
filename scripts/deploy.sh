#!/bin/bash

################################################################################
# CloudLaunch Deployment Script
# 
# This script deploys the CloudLaunch application using Docker Compose.
# It includes health checks and rollback capabilities.
#
# Prerequisites:
#   - Docker and Docker Compose installed
#   - Docker daemon running
#   - Sufficient system resources
#
# Usage:
#   ./scripts/deploy.sh [environment]
#   ./scripts/deploy.sh dev
################################################################################

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Configuration
ENVIRONMENT=${1:-dev}
COMPOSE_FILE="docker-compose.yml"
BACKUP_DIR="/tmp/cloudlaunch-backups"
TIMESTAMP=$(date +%Y%m%d_%H%M%S)

echo -e "${GREEN}=== CloudLaunch Deployment Script ===${NC}"
echo "Environment: ${ENVIRONMENT}"
echo "Timestamp: ${TIMESTAMP}"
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

# Function to check prerequisites
check_prerequisites() {
    print_info "Checking prerequisites..."
    
    # Check Docker
    if ! command -v docker &> /dev/null; then
        print_error "Docker is not installed"
        exit 1
    fi
    
    # Check Docker Compose
    if ! command -v docker-compose &> /dev/null; then
        print_error "Docker Compose is not installed"
        exit 1
    fi
    
    # Check if Docker daemon is running
    if ! docker info &> /dev/null; then
        print_error "Docker daemon is not running"
        exit 1
    fi
    
    print_info "Prerequisites check passed"
}

# Function to backup current deployment
backup_deployment() {
    print_info "Backing up current deployment..."
    
    mkdir -p "${BACKUP_DIR}"
    
    # Backup docker-compose.yml if it exists
    if [ -f "${COMPOSE_FILE}" ]; then
        cp "${COMPOSE_FILE}" "${BACKUP_DIR}/${COMPOSE_FILE}.${TIMESTAMP}"
        print_info "Backup created: ${BACKUP_DIR}/${COMPOSE_FILE}.${TIMESTAMP}"
    fi
    
    # Save current running containers
    docker ps --format "{{.Names}}" > "${BACKUP_DIR}/running-containers.${TIMESTAMP}" 2>/dev/null || true
}

# Function to stop existing containers
stop_existing() {
    print_info "Stopping existing containers..."
    
    if docker-compose -f "${COMPOSE_FILE}" ps -q &> /dev/null; then
        docker-compose -f "${COMPOSE_FILE}" down
        print_info "Existing containers stopped"
    else
        print_warning "No existing containers found"
    fi
}

# Function to build and start containers
deploy_application() {
    print_info "Building and starting containers..."
    
    # Build images
    docker-compose -f "${COMPOSE_FILE}" build --no-cache
    
    # Start services
    docker-compose -f "${COMPOSE_FILE}" up -d
    
    print_info "Application deployed"
}

# Function to perform health checks
health_check() {
    print_info "Performing health checks..."
    
    local max_attempts=30
    local attempt=1
    local health_url="http://localhost:5000/health"
    
    while [ $attempt -le $max_attempts ]; do
        if curl -f -s "${health_url}" > /dev/null 2>&1; then
            print_info "Health check passed"
            return 0
        fi
        
        print_warning "Health check attempt ${attempt}/${max_attempts} failed, retrying..."
        sleep 2
        ((attempt++))
    done
    
    print_error "Health check failed after ${max_attempts} attempts"
    return 1
}

# Function to show deployment status
show_status() {
    print_info "Deployment status:"
    docker-compose -f "${COMPOSE_FILE}" ps
}

# Main deployment flow
main() {
    check_prerequisites
    backup_deployment
    stop_existing
    deploy_application
    
    # Wait for containers to be ready
    print_info "Waiting for containers to be ready..."
    sleep 10
    
    if health_check; then
        show_status
        print_info "Deployment completed successfully!"
        echo ""
        echo "Access the application at:"
        echo "  - Flask App: http://localhost:5000"
        echo "  - Nginx: http://localhost:80"
        echo "  - Prometheus: http://localhost:9090"
        echo "  - Grafana: http://localhost:3000 (admin / GRAFANA_ADMIN_PASSWORD)"
    else
        print_error "Deployment failed, initiating rollback..."
        rollback
        exit 1
    fi
}

# Function to rollback deployment
rollback() {
    print_warning "Rolling back deployment..."
    
    # Stop current deployment
    docker-compose -f "${COMPOSE_FILE}" down
    
    # Restore from backup if exists
    if [ -f "${BACKUP_DIR}/${COMPOSE_FILE}.${TIMESTAMP}" ]; then
        print_info "Restoring from backup..."
        # In a real scenario, you would restore the previous version
        print_warning "Manual intervention may be required to restore previous version"
    fi
    
    print_warning "Rollback completed"
}

# Run main function
main "$@"
