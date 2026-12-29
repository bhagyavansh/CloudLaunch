#!/bin/bash

################################################################################
# CloudLaunch Health Check Script
# 
# This script performs comprehensive health checks on the CloudLaunch
# application and its monitoring stack.
#
# Prerequisites:
#   - Docker and Docker Compose installed
#   - Application deployed via Docker Compose
#
# Usage:
#   ./scripts/health-check.sh
################################################################################

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Configuration
COMPOSE_FILE="docker-compose.yml"

echo -e "${GREEN}=== CloudLaunch Health Check Script ===${NC}"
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

print_success() {
    echo -e "${GREEN}[PASS]${NC} $1"
}

print_fail() {
    echo -e "${RED}[FAIL]${NC} $1"
}

# Function to check HTTP endpoint
check_endpoint() {
    local name=$1
    local url=$2
    local expected_code=${3:-200}
    
    echo -n "Checking ${name}... "
    
    local status_code=$(curl -s -o /dev/null -w "%{http_code}" "${url}" || echo "000")
    
    if [ "${status_code}" == "${expected_code}" ]; then
        print_success "${name} returned ${status_code}"
        return 0
    else
        print_fail "${name} returned ${status_code} (expected ${expected_code})"
        return 1
    fi
}

# Function to check Docker container
check_container() {
    local name=$1
    
    echo -n "Checking container ${name}... "
    
    if docker ps --format "{{.Names}}" | grep -q "^${name}$"; then
        local status=$(docker inspect --format='{{.State.Health.Status}}' "${name}" 2>/dev/null || echo "no-healthcheck")
        
        if [ "${status}" == "healthy" ] || [ "${status}" == "no-healthcheck" ]; then
            print_success "${name} is running (${status})"
            return 0
        else
            print_fail "${name} is ${status}"
            return 1
        fi
    else
        print_fail "${name} is not running"
        return 1
    fi
}

# Function to check container logs for errors
check_logs_for_errors() {
    local name=$1
    local lines=50
    
    echo -n "Checking ${name} logs for errors... "
    
    local error_count=$(docker logs --tail "${lines}" "${name}" 2>&1 | grep -i "error\|exception\|failed" | wc -l)
    
    if [ "${error_count}" -eq 0 ]; then
        print_success "No errors found in last ${lines} lines"
        return 0
    else
        print_warning "${error_count} potential errors found in last ${lines} lines"
        return 1
    fi
}

# Main health check flow
main() {
    local failed_checks=0
    
    print_info "Starting health checks..."
    echo ""
    
    # Check containers
    print_info "=== Container Status ==="
    check_container "cloudlaunch-app" || ((failed_checks+=1))
    check_container "cloudlaunch-nginx" || ((failed_checks+=1))
    check_container "cloudlaunch-prometheus" || ((failed_checks+=1))
    check_container "cloudlaunch-grafana" || ((failed_checks+=1))
    echo ""
    
    # Check application endpoints
    print_info "=== Application Endpoints ==="
    check_endpoint "Flask App Root" "http://localhost:5000/" || ((failed_checks+=1))
    check_endpoint "Health Endpoint" "http://localhost:5000/health" || ((failed_checks+=1))
    check_endpoint "Readiness Endpoint" "http://localhost:5000/ready" || ((failed_checks+=1))
    check_endpoint "Metrics Endpoint" "http://localhost:5000/metrics" || ((failed_checks+=1))
    echo ""
    
    #Check Nginx
    print_info "=== Nginx Proxy ==="
    check_endpoint "Nginx Root" "http://localhost:80/" || ((failed_checks+=1))
    check_endpoint "Nginx Health" "http://localhost:80/health" || ((failed_checks+=1))
    echo ""
    
    # Check monitoring stack
    print_info "=== Monitoring Stack ==="
    check_endpoint "Prometheus" "http://localhost:9090/-/healthy" || ((failed_checks+=1))
    check_endpoint "Grafana" "http://localhost:3000/api/health" || ((failed_checks+=1))
    echo ""
    
    # Check container logs
    print_info "=== Container Logs ==="
    check_logs_for_errors "cloudlaunch-app" || true
    check_logs_for_errors "cloudlaunch-nginx" || true
    echo ""
    
    # Summary
    print_info "=== Health Check Summary ==="
    if [ ${failed_checks} -eq 0 ]; then
        print_success "All health checks passed!"
        exit 0
    else
        print_fail "${failed_checks} health check(s) failed"
        exit 1
    fi
}

# Run main function
main
