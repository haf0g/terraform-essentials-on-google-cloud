#!/bin/bash
set -e  # stop on first error

# Lab-specific variables
PROJECT_ID="qwiklabs-gcp-02-a92a2ebbe44a"
REGION="us-east1"
ZONE="us-east1-c"
STATE_BUCKET="${PROJECT_ID}-terraform-state"
VPC_NAME="custom-vpc-network"
SUBNET_NAME="subnet-us"
SUBNET_CIDR="10.10.1.0/24"

echo " Setting project, region, and zone..."
gcloud config set project $PROJECT_ID
gcloud config set compute/region $REGION
gcloud config set compute/zone $ZONE

echo " Creating GCS bucket for Terraform state..."
gcloud storage buckets create gs://$STATE_BUCKET \
  --project=$PROJECT_ID \
  --location=us

echo " Enabling Cloud Resource Manager API..."
gcloud services enable cloudresourcemanager.googleapis.com --project=$PROJECT_ID

echo " Preparing Terraform configuration..."
mkdir -p terraform-vpc && cd terraform-vpc

# main.tf
cat > main.tf <<EOF
terraform {
  required_providers {
    google = {
      source  = "hashicorp/google"
      version = "~> 4.0"
    }
  }
  backend "gcs" {
    bucket = "$STATE_BUCKET"
    prefix = "terraform/state"
  }
}

provider "google" {
  project = "$PROJECT_ID"
  region  = "$REGION"
}

resource "google_compute_network" "vpc_network" {
  name                    = "$VPC_NAME"
  auto_create_subnetworks = false
}

resource "google_compute_subnetwork" "subnet_us" {
  name            = "$SUBNET_NAME"
  ip_cidr_range   = "$SUBNET_CIDR"
  region          = "$REGION"
  network         = google_compute_network.vpc_network.id
}

resource "google_compute_firewall" "allow_ssh" {
  name    = "allow-ssh"
  network = google_compute_network.vpc_network.name
  allow {
    protocol = "tcp"
    ports    = ["22"]
  }
  source_ranges = ["0.0.0.0/0"]
}

resource "google_compute_firewall" "allow_icmp" {
  name    = "allow-icmp"
  network = google_compute_network.vpc_network.name
  allow {
    protocol = "icmp"
  }
  source_ranges = ["0.0.0.0/0"]
}
EOF

# variables.tf
cat > variables.tf <<EOF
variable "project_id" {
  type        = string
  description = "The ID of the Google Cloud project"
  default     = "$PROJECT_ID"
}

variable "region" {
  type        = string
  description = "The region to deploy resources in"
  default     = "$REGION"
}
EOF

# outputs.tf
cat > outputs.tf <<EOF
output "network_name" {
  value       = google_compute_network.vpc_network.name
  description = "The name of the VPC network"
}

output "subnet_name" {
  value       = google_compute_subnetwork.subnet_us.name
  description = "The name of the subnetwork"
}
EOF

echo " Initializing Terraform..."
terraform init

echo " Planning Terraform changes..."
terraform plan

echo " Applying Terraform config..."
terraform apply -auto-approve

echo "= Lab resources created successfully!"
echo "VPC: $VPC_NAME"
echo "Subnet: $SUBNET_NAME"

# Optional cleanup
read -p "Do you want to destroy the created resources? (y/n): " ANSWER
if [[ "$ANSWER" == "y" || "$ANSWER" == "Y" ]]; then
  terraform destroy -auto-approve
  echo " Resources destroyed!"
else
  echo " Remember to run 'terraform destroy' later to avoid extra usage."
fi
