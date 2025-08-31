#!/bin/bash
set -e  # stoppe le script en cas d'erreur

# -------------------------
# Variables
# -------------------------
PROJECT_ID="qwiklabs-gcp-02-945bc590bd18"
BUCKET_NAME="${PROJECT_ID}-tf-state"
REGION="us-east1"
ZONE="us-east1-d"

echo ">>> Étape 1: Configuration du projet"
gcloud config set project $PROJECT_ID

echo ">>> Étape 2: Création du bucket pour le state Terraform"
gsutil mb -l $REGION gs://$BUCKET_NAME || echo "Bucket déjà existant"
gsutil versioning set on gs://$BUCKET_NAME

echo ">>> Étape 3: Création des fichiers Terraform"
cat > main.tf <<EOF
terraform {
  required_providers {
    google = {
      source  = "hashicorp/google"
      version = "~> 4.0"
    }
  }
  backend "gcs" {
    bucket = "$BUCKET_NAME"
    prefix = "terraform/state"
  }
}

provider "google" {
  project = var.project_id
  region  = var.region
}

resource "google_compute_instance" "default" {
  name         = "terraform-instance"
  machine_type = "e2-micro"
  zone         = var.zone

  boot_disk {
    initialize_params {
      image = "debian-cloud/debian-12"
    }
  }

  network_interface {
    subnetwork = "default"

    access_config {
    }
  }
}
EOF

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

variable "zone" {
  type        = string
  description = "The zone to deploy resources in"
  default     = "$ZONE"
}
EOF

echo ">>> Étape 4: Initialisation Terraform"
terraform init

echo ">>> Étape 5: Planification Terraform"
terraform plan

echo ">>> Étape 6: Application Terraform (création de l’instance)"
terraform apply -auto-approve

echo ">>> Étape 7: Vérification de l’instance"
gcloud compute instances list --filter="name=terraform-instance"

echo ">>> Étape 8: Attente avant destruction (30s)"
sleep 30

echo ">>> Étape 9: Destruction des ressources Terraform"
terraform destroy -auto-approve

echo ">>> Lab terminé avec succès !"
