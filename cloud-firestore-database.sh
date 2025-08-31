#!/bin/bash

# === CONFIGURATION ===
PROJECT_ID="qwiklabs-gcp-00-e555f6d691ca"
BUCKET_NAME="qwiklabs-gcp-00-e555f6d691ca-tf-state"
REGION="us-east1"
LOCATION_ID="nam5"

echo "=== Configuration du projet Google Cloud ==="
gcloud config set project $PROJECT_ID

echo "=== Activation de l'API Cloud Firestore ==="
gcloud services enable firestore.googleapis.com

echo "=== Activation de l'API Cloud Build ==="
gcloud services enable cloudbuild.googleapis.com

echo "=== Création du bucket Cloud Storage pour l'état Terraform ==="
gcloud storage buckets create gs://$BUCKET_NAME --location=us --quiet

# === Créer les fichiers Terraform ===

echo "=== Création des fichiers Terraform ==="

# main.tf - CORRIGÉ : valeurs hardcoded dans le backend
cat > main.tf << EOF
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
  project = "$PROJECT_ID"
  region  = "$REGION"
}

resource "google_firestore_database" "default" {
  name          = "default"
  project       = "$PROJECT_ID"
  location_id   = "$LOCATION_ID"
  type          = "FIRESTORE_NATIVE"
}

output "firestore_database_name" {
  value       = google_firestore_database.default.name
  description = "The name of the Cloud Firestore database."
}
EOF

# variables.tf - OPTIONNEL : on peut le garder pour d'autres usages
cat > variables.tf << EOF
variable "project_id" {
  type        = string
  description = "The ID of the Google Cloud project."
  default     = "$PROJECT_ID"
}

variable "bucket_name" {
  type        = string
  description = "Bucket name for terraform state"
  default     = "$BUCKET_NAME"
}
EOF

# outputs.tf
cat > outputs.tf << 'EOF'
output "project_id" {
  value       = var.project_id
  description = "The ID of the Google Cloud project."
}

output "bucket_name" {
  value       = var.bucket_name
  description = "The name of the bucket to store terraform state."
}
EOF

echo "=== Initialisation de Terraform ==="
terraform init

echo "=== Plan Terraform (vérification des changements) ==="
terraform plan

echo "=== Application de la configuration Terraform ==="
terraform apply -auto-approve

# === Vérification (optionnelle) ===
echo "=== Vérification : Ouvrir la console Google Cloud Firestore ==="
echo "Allez sur : https://console.cloud.google.com/firestore/databases?project=$PROJECT_ID"
echo "Vérifiez que la base de données 'default' est bien créée."

# === Nettoyage des ressources ===
echo "=== Démarrage du nettoyage (terraform destroy) ==="
terraform destroy -auto-approve

echo "===  Lab terminé avec succès ! ==="
echo "Toutes les ressources ont été créées puis détruites."
echo "Vous pouvez maintenant fermer le lab."