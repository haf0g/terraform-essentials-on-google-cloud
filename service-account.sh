#!/bin/bash
set -e  # stop on first error

# Lab-specific variables
PROJECT_ID="qwiklabs-gcp-03-3544445d89db"
REGION="us-central1"
ZONE="us-central1-c"
STATE_BUCKET="${PROJECT_ID}-tf-state"
SA_NAME="terraform-sa"

echo "-> Setting project, region, and zone..."
gcloud config set project $PROJECT_ID
gcloud config set compute/region $REGION
gcloud config set compute/zone $ZONE

echo "-> Enabling IAM API..."
gcloud services enable iam.googleapis.com --project=$PROJECT_ID

echo "-> Creating GCS bucket for Terraform state..."
gcloud storage buckets create gs://$STATE_BUCKET \
  --project=$PROJECT_ID \
  --location=$REGION \
  --uniform-bucket-level-access

echo "-> Enabling versioning on the state bucket..."
gsutil versioning set on gs://$STATE_BUCKET

echo "-> Preparing Terraform configuration..."
mkdir -p terraform-service-account && cd terraform-service-account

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
  project = var.project_id
  region  = var.region 
}

resource "google_service_account" "default" {
  account_id   = "$SA_NAME"
  display_name = "Terraform Service Account"
}
EOF

# variables.tf
cat > variables.tf <<EOF
variable "project_id" {
  type = string
  description = "The GCP project ID"
  default = "$PROJECT_ID"
}

variable "region" {
  type = string
  description = "The GCP region"
  default = "$REGION"
}
EOF

echo "-> Initializing Terraform..."
terraform init

echo "-> Applying Terraform configuration..."
terraform apply -auto-approve

echo "-> Listing service accounts in the project..."
gcloud iam service-accounts list --project=$PROJECT_ID


echo " Lab completed successfully!"
