#!/bin/bash
set -e  # stop on first error

# Lab-specific variables
PROJECT_ID="qwiklabs-gcp-02-488833998b34"
REGION="us-central1"
ZONE="us-central1-b"
STATE_BUCKET="${PROJECT_ID}-tf-state"
TF_BUCKET="${PROJECT_ID}-my-terraform-bucket"

echo " Setting project, region, and zone..."
gcloud config set project $PROJECT_ID
gcloud config set compute/region $REGION
gcloud config set compute/zone $ZONE

echo " Creating GCS bucket for Terraform state..."
gcloud storage buckets create gs://$STATE_BUCKET \
  --project=$PROJECT_ID \
  --location=$REGION \
  --uniform-bucket-level-access

echo " Enabling versioning on the state bucket..."
gsutil versioning set on gs://$STATE_BUCKET

echo " Preparing Terraform configuration..."
mkdir -p terraform-gcs && cd terraform-gcs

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

resource "google_storage_bucket" "default" {
  name          = "$TF_BUCKET"
  location      = "$REGION"
  force_destroy = true

  storage_class = "STANDARD"
  versioning {
    enabled = true
  }
}
EOF

echo " Initializing Terraform..."
terraform init

echo " Planning Terraform changes..."
terraform plan

echo " Applying Terraform config..."
terraform apply -auto-approve

echo " Verifying bucket creation..."
gsutil ls gs://$TF_BUCKET

echo " = Lab completed successfully!"

# Optional cleanup
read -p "Do you want to destroy the created resources? (y/n): " ANSWER
if [[ "$ANSWER" == "y" || "$ANSWER" == "Y" ]]; then
  terraform destroy -auto-approve
  echo " Resources destroyed!"
else
  echo "Remember to run 'terraform destroy' later to avoid extra usage."
fi
