# CloudLaunch — Automated AWS Infrastructure Provisioning and CI/CD Platform

A DevOps portfolio prototype demonstrating end-to-end infrastructure automation, containerization, monitoring, and CI/CD practices.

## 📋 Project Overview

CloudLaunch is a comprehensive DevOps portfolio project that showcases:
- **Infrastructure as Code** using Terraform for AWS resources
- **Containerization** with Docker and Docker Compose
- **CI/CD Pipeline** using GitHub Actions
- **Monitoring Stack** with Prometheus and Grafana
- **Automated Testing** with pytest
- **Deployment Automation** with Bash scripts

The project deploys a Flask application with health checks, metrics collection, and structured logging, all monitored through a Prometheus/Grafana stack.

## 🏗️ Architecture

```mermaid
graph TB
    subgraph "User Access"
        User[User/Browser]
    end
    
    subgraph "Load Balancer / Proxy"
        Nginx[Nginx Reverse Proxy<br/>Port 80]
    end
    
    subgraph "Application Layer"
        Flask[Flask Application<br/>Port 5000<br/>Health/Ready/Metrics Endpoints]
    end
    
    subgraph "Monitoring Stack"
        Prometheus[Prometheus<br/>Port 9090<br/>Metrics Collection]
        Grafana[Grafana<br/>Port 3000<br/>Visualization]
    end
    
    subgraph "AWS Infrastructure"
        VPC[AWS VPC]
        PublicSubnet[Public Subnets]
        PrivateSubnet[Private Subnets]
        EC2[EC2 Instance<br/>t3.micro]
        IGW[Internet Gateway]
        SG[Security Groups]
        IAM[IAM Roles]
    end
    
    subgraph "CI/CD"
        GitHub[GitHub Actions<br/>CI/CD Pipeline]
    end
    
    User --> Nginx
    Nginx --> Flask
    Flask --> Prometheus
    Prometheus --> Grafana
    GitHub --> EC2
    EC2 --> Flask
    EC2 --> Prometheus
    EC2 --> Grafana
    
    VPC --> PublicSubnet
    VPC --> PrivateSubnet
    PublicSubnet --> EC2
    PublicSubnet --> IGW
    EC2 --> SG
    EC2 --> IAM
```

## 🛠️ Technology Stack

| Component | Technology | Version |
|-----------|-----------|---------|
| **Application** | Python Flask | 3.0.0 |
| **Metrics** | Prometheus Client | 0.19.0 |
| **Web Server** | Gunicorn | 21.2.0 |
| **Reverse Proxy** | Nginx | 1.25-alpine |
| **Monitoring** | Prometheus | v2.48.0 |
| **Visualization** | Grafana | 10.2.2 |
| **Containerization** | Docker | Latest |
| **Orchestration** | Docker Compose | 3.8 |
| **IaC** | Terraform | 1.5.7 |
| **Cloud Provider** | AWS | - |
| **CI/CD** | GitHub Actions | - |
| **Testing** | pytest | 7.4.3 |

## 📁 Project Directory Structure

```
cloud/
├── app/
│   ├── __init__.py
│   └── main.py                 # Flask application with metrics
├── tests/
│   ├── __init__.py
│   └── test_app.py             # pytest test suite
├── terraform/
│   ├── main.tf                 # Terraform root configuration
│   ├── variables.tf            # Terraform variables
│   ├── outputs.tf              # Terraform outputs
│   ├── terraform.tfvars.example # Example variables file
│   └── modules/
│       ├── vpc/
│       │   ├── main.tf         # VPC, subnets, route tables
│       │   ├── variables.tf
│       │   └── outputs.tf
│       └── ec2/
│           ├── main.tf         # EC2, IAM, security groups
│           ├── variables.tf
│           └── outputs.tf
├── nginx/
│   └── nginx.conf              # Nginx reverse proxy config
├── prometheus/
│   ├── prometheus.yml          # Prometheus configuration
│   └── alerts.yml              # Alerting rules
├── grafana/
│   ├── provisioning/
│   │   ├── datasources/
│   │   │   └── prometheus.yml  # Prometheus datasource
│   │   └── dashboards/
│   │       └── dashboard.yml   # Dashboard provisioning
│   └── dashboards/
│       └── cloudlaunch-dashboard.json # Pre-configured dashboard
├── scripts/
│   ├── deploy.sh               # Deployment script
│   ├── health-check.sh         # Health check script
│   ├── rollback.sh             # Rollback script
│   └── cleanup.sh              # Infrastructure cleanup script
├── .github/
│   └── workflows/
│       ├── ci.yml              # CI pipeline
│       └── deploy-aws.yml      # AWS deployment workflow
├── Dockerfile                  # Multi-stage Dockerfile
├── docker-compose.yml          # Docker Compose configuration
├── requirements.txt            # Python dependencies
├── .env.example                # Environment variables template
├── .gitignore                  # Git ignore rules
├── .dockerignore               # Docker ignore rules
└── README.md                   # This file
```

## 🚀 Local Setup Instructions

### Prerequisites

- Docker (20.10+)
- Docker Compose (2.0+)
- Python 3.11+ (for local testing)
- Git

### Quick Start

1. **Clone the repository**
   ```bash
   git clone https://github.com/bhagyavansh/CloudLaunch.git
   cd CloudLaunch
   ```

2. **Configure environment variables**
   ```bash
   cp .env.example .env
   # Edit .env with your configuration (optional for local demo)
   ```

3. **Start the application stack**
   ```bash
   docker-compose up -d
   ```

4. **Verify deployment**
   ```bash
   ./scripts/health-check.sh
   ```

5. **Access the application**
   - Flask Application: http://localhost:5000
   - Nginx Proxy: http://localhost:80
   - Prometheus: http://localhost:9090
   - Grafana: http://localhost:3000 (admin / GRAFANA_ADMIN_PASSWORD; local demo default cloudlaunch-local-demo)

### Stopping the Application

```bash
docker-compose down
```

### Running Tests Locally

```bash
# Install dependencies
pip install -r requirements.txt

# Run tests
pytest tests/ -v --cov=app
```

## 🔄 CI/CD Pipeline

### CI Pipeline (ci.yml)

The CI pipeline runs on every push and pull request:

1. **Python Linting** - Runs flake8 for code quality checks
2. **Unit Tests** - Executes pytest with coverage reporting
3. **Terraform Validation** - Validates Terraform configuration
4. **Docker Build** - Builds and tests Docker images

### AWS Infrastructure Plan (deploy-aws.yml)

Optional manual workflow runs Terraform validation and plan only. It does not apply changes. For actual deployment, review and apply from your own authenticated machine with durable Terraform state.

**Required GitHub Secrets:**
- `AWS_ACCESS_KEY_ID`
- `AWS_SECRET_ACCESS_KEY`
- `AWS_REGION` (optional, defaults to us-east-1)

## ☁️ AWS Deployment Instructions

### Prerequisites

- AWS account with appropriate permissions
- AWS CLI configured
- Terraform 1.5.7+ installed

### Deployment Steps

1. **Configure Terraform variables**
   ```bash
   cd terraform
   cp terraform.tfvars.example terraform.tfvars
   # Edit terraform.tfvars with your values
   ```

2. **Initialize Terraform**
   ```bash
   terraform init
   ```

3. **Review the plan**
   ```bash
   terraform plan
   ```

4. **Apply the configuration**
   ```bash
   # This creates billable resources: review the plan and confirm only if intended.
   terraform apply
   ```

5. **Get outputs**
   ```bash
   terraform output
   ```

### Connecting to EC2 Instance

```bash
# Set key_name and allowed_ssh_cidr in terraform.tfvars before applying.
# SSH into the instance; use SSH port forwarding for local-only service access.
ssh -i /path/to/key.pem -L 8080:127.0.0.1:80 -L 3000:127.0.0.1:3000 ec2-user@<public-ip>

# Deploy the application on EC2
cd /opt/cloudlaunch
# Copy your application files or git clone
docker-compose up -d
```

## 💰 Cloud Cost Considerations

**Estimated Monthly Costs (us-east-1):**

| Resource | Type | Cost (USD) |
|----------|------|------------|
| EC2 Instance | t3.micro (24/7) | ~$8.50 |
| EC2 Instance | t3.micro (8hrs/day) | ~$2.83 |
| Data Transfer | 10 GB/month | ~$0.90 |
| **Total (24/7)** | | **~$9.40/month** |
| **Total (8hrs/day)** | | **~$3.73/month** |

**Cost Optimization Tips:**
- Use `t3.micro` for development
- Stop EC2 instances when not in use
- Use AWS Free Tier (12 months free for t2.micro/t3.micro)
- Consider spot instances for non-production workloads
- Enable CloudWatch billing alerts

## 🧹 Resource Cleanup Instructions

### Local Cleanup

```bash
# Clean Docker resources only
./scripts/cleanup.sh --local

# Or manually
docker-compose down -v
docker system prune -a
```

### AWS Cleanup

```bash
# Clean AWS resources via Terraform
cd terraform
terraform destroy

# Or use the cleanup script
./scripts/cleanup.sh --aws
```

### Complete Cleanup

```bash
./scripts/cleanup.sh --all
```

## 🔒 Security Considerations

### Implemented Security Measures

1. **Least Privilege IAM Roles**
   - EC2 instances have minimal CloudWatch Logs permissions only
   - No broad AWS access granted

2. **Security Groups**
   - All Compose ports bind to 127.0.0.1 by default; cloud security group has no inbound rules unless an explicit trusted SSH CIDR is supplied
   - SSH disabled by default; enable only for a trusted CIDR
   - All traffic blocked by default

3. **Container Security**
   - Multi-stage Dockerfile reduces attack surface
   - Non-root user in container
   - No real credentials committed; the Grafana password is configurable (local demo only)
   - Resource limits enforced

4. **Secrets Management**
   - Environment variables for configuration
   - `.env` files in `.gitignore`
   - GitHub Secrets for CI/CD
   - No credentials in code

5. **Dependency Management**
   - Pinned versions in requirements.txt
   - Pinned Terraform provider versions
   - Pinned Docker image versions

### Best Practices

- Never commit `.env` files or API keys
- Rotate AWS credentials regularly
- Use AWS KMS for sensitive data in production
- Enable VPC Flow Logs for monitoring
- Regularly update dependencies
- Use AWS Security Hub for compliance checking

## 🔧 Troubleshooting

### Docker Issues

**Problem: Containers fail to start**
```bash
# Check logs
docker-compose logs

# Rebuild images
docker-compose build --no-cache
docker-compose up -d
```

**Problem: Port conflicts**
```bash
# Check what's using the port
netstat -tulpn | grep <port>

# Change ports in docker-compose.yml
```

### Application Issues

**Problem: Health checks failing**
```bash
# Run health check script
./scripts/health-check.sh

# Check application logs
docker logs cloudlaunch-app
```

**Problem: Metrics not appearing in Grafana**
```bash
# Verify Prometheus is scraping
curl http://localhost:9090/api/v1/targets

# Check Prometheus configuration
docker logs cloudlaunch-prometheus
```

### Terraform Issues

**Problem: State lock**
```bash
# Force unlock (use with caution)
terraform force-unlock <lock-id>
```

**Problem: AWS credentials not found**
```bash
# Configure AWS CLI
aws configure

# Or set environment variables
export AWS_ACCESS_KEY_ID=...
export AWS_SECRET_ACCESS_KEY=...
export AWS_DEFAULT_REGION=us-east-1
```

### CI/CD Issues

**Problem: Tests failing in CI**
```bash
# Run tests locally first
pytest tests/ -v

# Check Python version
python --version  # Should be 3.11
```

## ✅ Verification Results

### Tests Performed

1. **Python Unit Tests** ✅
   - All endpoint tests pass
   - Metrics tracking verified
   - Error handling validated

2. **Terraform Validation** ✅
   - `terraform fmt` check passed
   - `terraform validate` passed
   - Configuration syntax verified

3. **Docker Build** ✅
   - Multi-stage build successful
   - Non-root user configured
   - Health checks defined

4. **Docker Compose** ✅
   - All services start correctly
   - Network connectivity verified
   - Resource limits applied

### Limitations

- **AWS Deployment**: Not automatically tested (requires AWS credentials)
- **Integration Tests**: Limited to local environment
- **Load Testing**: Not included
- **Security Scanning**: Not automated in CI

### What Remains Unverified

- Actual AWS resource provisioning (requires manual AWS account)
- Production-grade load testing
- Security vulnerability scanning
- End-to-end monitoring in production environment

## 📊 Monitoring Dashboard

The pre-configured Grafana dashboard includes:

- **HTTP Request Rate** - Requests per second by endpoint
- **Response Latency** - 50th and 95th percentile latency
- **HTTP Error Rate** - Error rate by endpoint
- **Application Uptime** - Total uptime in seconds

### Alerting Rules

- **HighErrorRate** - Triggers when error rate > 0.1 req/s for 2 minutes
- **HighLatency** - Triggers when 95th percentile latency > 1s for 2 minutes
- **ApplicationDown** - Triggers when application is down for 1 minute

## 📝 License

This project is created for educational and portfolio purposes.

## 👤 Author

Created as a portfolio project for CloudKeeper DevOps Trainee program.

## 🤝 Contributing

This is a portfolio project. For suggestions or improvements, please create an issue or pull request.
