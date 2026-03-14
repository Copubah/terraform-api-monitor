# Terraform Deployed Linux API Monitoring System on AWS

Provisions a full AWS networking stack and deploys a Python REST + GraphQL API
server on EC2, fully automated with Terraform and a Bash bootstrap script.

---

## Project Structure

```
terraform-api-monitor/
├── terraform/
│   ├── provider.tf       # AWS provider and Terraform version constraints
│   ├── variables.tf      # Input variable declarations
│   ├── main.tf           # Core infrastructure (VPC, subnet, IGW, SG, EC2)
│   ├── outputs.tf        # Useful output values after apply
│   └── terraform.tfvars  # Variable values (edit before deploying)
├── scripts/
│   └── user-data.sh      # EC2 bootstrap script (runs on first boot)
├── app/
│   └── main.py           # FastAPI application (REST + GraphQL)
└── README.md
```

---

## Prerequisites

- [Terraform >= 1.3](https://developer.hashicorp.com/terraform/install)
- AWS CLI configured (`aws configure`)
- An AWS account with EC2/VPC permissions
- (Optional) An EC2 key pair for SSH access

---

## Quick Start

### 1. Configure variables

Edit `terraform/terraform.tfvars`:

```hcl
aws_region   = "us-east-1"
key_name     = "your-key-pair-name"   # leave empty to skip SSH
```

> If deploying outside us-east-1, update `ami_id` with the correct
> Ubuntu 22.04 LTS AMI for your region.

### 2. Deploy

```bash
cd terraform

terraform init
terraform plan
terraform apply
```

Terraform will output the public IP and ready-to-use URLs once complete.

### 3. Test the API

Wait ~2 minutes for the user-data bootstrap to finish, then:

```bash
# REST — health check
curl http://<public-ip>/

# REST — external API check
curl http://<public-ip>/check

# GraphQL — health query
curl -X POST http://<public-ip>/graphql \
  -H "Content-Type: application/json" \
  -d '{"query": "{ health }"}'

# GraphQL — API status query
curl -X POST http://<public-ip>/graphql \
  -H "Content-Type: application/json" \
  -d '{"query": "{ checkApi { targetUrl statusCode reachable } }"}'
```

You can also open the interactive GraphQL playground at:
`http://<public-ip>/graphql`

### 4. SSH into the server (if key_name is set)

```bash
ssh -i <your-key.pem> ubuntu@<public-ip>

# Check service status
sudo systemctl status api-monitor

# View live logs
sudo journalctl -u api-monitor -f
```

### 5. Tear down

```bash
terraform destroy
```

---

## File-by-File Breakdown

### terraform/provider.tf
Pins the AWS provider version and sets the deployment region via variable.

### terraform/variables.tf
Declares all configurable inputs: region, project name, CIDR blocks,
instance type, AMI ID, and optional key pair name.

### terraform/main.tf
Provisions the full networking stack and compute:
- VPC with DNS support enabled
- Internet Gateway attached to the VPC
- Public subnet with auto-assign public IP
- Route table with a default route (0.0.0.0/0) via the IGW
- Security group allowing inbound SSH (22) and HTTP (80)
- EC2 Ubuntu instance with the bootstrap script injected as user data

### terraform/outputs.tf
Exposes the instance public IP, DNS, API URL, GraphQL URL, VPC ID,
and a ready-to-run SSH command after `terraform apply`.

### terraform/terraform.tfvars
The values file — the only file you need to edit before deploying.

### scripts/user-data.sh
A Bash script that runs as root on the EC2 instance's first boot:
1. Updates and upgrades system packages
2. Installs Python 3, pip, and venv
3. Creates `/opt/api-monitor` and a Python virtual environment
4. Installs FastAPI, Uvicorn, strawberry-graphql, and httpx
5. Writes `main.py` to disk
6. Creates and enables a systemd service so the API starts on reboot

### app/main.py
The FastAPI application with three endpoints:
- `GET /` — health check, returns status and endpoint map
- `GET /check` — calls httpbin.org and returns the HTTP status code
- `/graphql` — Strawberry GraphQL endpoint with `health` and `checkApi` queries

---

## Skills Demonstrated

| Skill | Where |
|---|---|
| Linux server admin | systemd service, venv, apt, file management in user-data.sh |
| AWS cloud infrastructure | VPC, IGW, subnet, route table, security group, EC2 |
| Networking | Custom VPC CIDR, public subnet, internet routing, port-level SG rules |
| Terraform / IaC | Full resource graph in main.tf, variables, outputs, tfvars |
| Python API development | FastAPI app with typed responses and error handling |
| REST API | GET / and GET /check endpoints |
| GraphQL | Strawberry schema with Query type, served via FastAPI router |
| Bash scripting | Automated server bootstrap with logging and systemd integration |

---

## Notes

- The AMI ID `ami-0c7217cdde317cfec` is Ubuntu 22.04 LTS in `us-east-1`.
  Find the correct ID for other regions at:
  https://cloud-images.ubuntu.com/locator/ec2/
- The security group opens port 22 to `0.0.0.0/0` for demo purposes.
  In production, restrict SSH to your IP.
- Bootstrap logs are written to `/var/log/user-data.log` on the instance.
