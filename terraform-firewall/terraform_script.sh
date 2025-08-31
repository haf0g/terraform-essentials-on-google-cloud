# Set your project, region, and zone
gcloud config set project qwiklabs-gcp-03-ae49cce3ce17
gcloud config set compute/region us-west1
gcloud config set compute/zone us-west1-a

# Create the GCS bucket for Terraform state
gcloud storage buckets create gs://qwiklabs-gcp-03-ae49cce3ce17-tf-state \
  --project=qwiklabs-gcp-03-ae49cce3ce17 \
  --location=us-west1 \
  --uniform-bucket-level-access

# Enable versioning
gsutil versioning set on gs://qwiklabs-gcp-03-ae49cce3ce17-tf-state

# Initialize Terraform
terraform init

# Preview changes
terraform plan

# Apply Terraform config
terraform apply   # type 'yes' when prompted

# Optional: Destroy resources after verification
#terraform destroy  # type 'yes' when prompted
