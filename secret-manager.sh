#!/bin/bash

# -------------------------------
# Google Cloud Secret Manager Lab
# -------------------------------

# Set your project ID
PROJECT_ID="qwiklabs-gcp-01-cf239ff277b0"

# Set secret name and value
SECRET_NAME="my-secret"
SECRET_VALUE="super-secret-password"

echo "1. Enabling Secret Manager API..."
gcloud services enable secretmanager.googleapis.com --project="$PROJECT_ID"

echo "2. Creating secret '$SECRET_NAME'..."
gcloud secrets create "$SECRET_NAME" --project="$PROJECT_ID"

echo "3. Adding a version with secret value..."
echo -n "$SECRET_VALUE" | gcloud secrets versions add "$SECRET_NAME" --data-file=- --project="$PROJECT_ID"

echo "4. Accessing the secret value directly..."
SECRET_OUTPUT=$(gcloud secrets versions access latest --secret="$SECRET_NAME" --project="$PROJECT_ID")
echo "Secret value: $SECRET_OUTPUT"

echo "5. Storing secret in environment variable MY_SECRET..."
export MY_SECRET="$SECRET_OUTPUT"

echo "6. Accessing secret from environment variable..."
echo "MY_SECRET: ${MY_SECRET}"

echo " =  Lab completed successfully!"
