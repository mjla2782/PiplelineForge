environment    = "dev"
region         = "us-central1"
project_id     = "your-gcp-project-id"
vpc_cidr       = "10.0.0.0/16"
machine_type   = "e2-small"
mig_target_size = 2
autoscaler_min_replicas = 2
autoscaler_max_replicas = 6