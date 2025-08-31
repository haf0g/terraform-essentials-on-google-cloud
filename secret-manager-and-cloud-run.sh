#!/bin/bash

set -euo pipefail
echo "-> Developer Essentials: Cloud Run + Secret Manager Lab"

# ------------------------------------------------
# Task 1: Configure environment
# ------------------------------------------------
PROJECT_ID="qwiklabs-gcp-01-f20e1eda482f"
REGION="us-west1"
gcloud config set project $PROJECT_ID
gcloud config set run/region $REGION

echo " Enabling required APIs..."
gcloud services enable secretmanager.googleapis.com run.googleapis.com artifactregistry.googleapis.com

# ------------------------------------------------
# Task 2: Create Secret in Secret Manager
# ------------------------------------------------
SECRET_NAME="arcade-secret"
SECRET_VALUE="t0ps3cr3t!"

echo " Creating Secret Manager secret: $SECRET_NAME"
gcloud secrets create $SECRET_NAME --replication-policy=automatic || echo "Secret already exists"
echo -n $SECRET_VALUE | gcloud secrets versions add $SECRET_NAME --data-file=-

# ------------------------------------------------
# Task 3: Prepare Python Flask App
# ------------------------------------------------
APP_DIR="arcade-app"
mkdir -p $APP_DIR
cd $APP_DIR

echo " Writing app.py"
cat <<EOF > app.py
import os
from flask import Flask, jsonify
from google.cloud import secretmanager
import logging

app = Flask(__name__)
logging.basicConfig(level=logging.INFO)

secret_manager_client = secretmanager.SecretManagerServiceClient()
PROJECT_ID = "$PROJECT_ID"
SECRET_ID = "$SECRET_NAME"

@app.route('/')
def get_secret():
    secret_version_name = f"projects/{PROJECT_ID}/secrets/{SECRET_ID}/versions/latest"
    try:
        logging.info(f"Accessing secret: {secret_version_name}")
        response = secret_manager_client.access_secret_version(request={"name": secret_version_name})
        secret_payload = response.payload.data.decode("UTF-8")
        return jsonify({"secret_id": SECRET_ID, "secret_value": secret_payload})
    except Exception as e:
        logging.error(f"Failed to retrieve secret '{SECRET_ID}': {e}")
        return jsonify({"error": str(e)}), 500

if __name__ == '__main__':
    app.run(host='0.0.0.0', port=int(os.environ.get('PORT', 8080)))
EOF

echo " Writing requirements.txt"
cat <<EOF > requirements.txt
Flask==3.*
google-cloud-secret-manager==2.*
EOF

# ------------------------------------------------
# Task 3: Build Docker Image & Push to Artifact Registry
# ------------------------------------------------
echo " Writing Dockerfile"
cat <<EOF > Dockerfile
FROM python:3.9-slim-buster
WORKDIR /app
COPY requirements.txt .
RUN pip3 install -r requirements.txt
COPY . .
CMD ["python3", "app.py"]
EOF

REPO_NAME="arcade-images"
IMAGE_URI="$REGION-docker.pkg.dev/$PROJECT_ID/$REPO_NAME/arcade-secret:latest"

echo " Creating Artifact Registry repo: $REPO_NAME"
gcloud artifacts repositories create $REPO_NAME --repository-format=docker --location=$REGION --description="Docker repository" || echo "Repo may already exist"

echo " Building Docker image"
docker build -t $IMAGE_URI .

echo " Testing Docker image locally"
docker run --rm -p 8080:8080 $IMAGE_URI &

# Wait a few seconds for the container to start
sleep 5
echo " Stopping local test container"
docker ps | grep arcade-secret | awk '{print $1}' | xargs -r docker stop

echo " Pushing Docker image to Artifact Registry"
docker push $IMAGE_URI

# ------------------------------------------------
# Task 4: Deploy to Cloud Run with Secret Integration
# ------------------------------------------------
SERVICE_ACCOUNT="arcade-service"
echo " Creating Cloud Run service account: $SERVICE_ACCOUNT"
gcloud iam service-accounts create $SERVICE_ACCOUNT \
  --display-name="Arcade Service Account" \
  --description="Service account for Cloud Run application" || echo "Service account may already exist"

echo " Granting secret access to Cloud Run service account"
gcloud secrets add-iam-policy-binding $SECRET_NAME \
  --member="serviceAccount:$SERVICE_ACCOUNT@$PROJECT_ID.iam.gserviceaccount.com" \
  --role="roles/secretmanager.secretAccessor"

SERVICE_NAME="arcade-service"
echo " Deploying application to Cloud Run: $SERVICE_NAME"
gcloud run deploy $SERVICE_NAME \
  --image=$IMAGE_URI \
  --region=$REGION \
  --set-secrets SECRET_ENV_VAR=$SECRET_NAME:latest \
  --service-account $SERVICE_ACCOUNT@$PROJECT_ID.iam.gserviceaccount.com \
  --allow-unauthenticated

# ------------------------------------------------
# Task 5: Verify Deployment
# ------------------------------------------------
SERVICE_URL=$(gcloud run services describe $SERVICE_NAME --region=$REGION --format='value(status.url)')
echo "Application deployed! Access it at:"
echo $SERVICE_URL

echo "Test secret retrieval using curl:"
curl $SERVICE_URL | jq

echo " = Lab complete!"
