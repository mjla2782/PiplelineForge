apiVersion: v1
kind: Config
current-context: ${cluster_name}
clusters:
- cluster:
    server: https://${cluster_endpoint}
    certificate-authority-data: ${cluster_ca}
  name: ${cluster_name}
contexts:
- context:
    cluster: ${cluster_name}
    user: ${cluster_name}
  name: ${cluster_name}
users:
- name: ${cluster_name}
  user:
    exec:
      apiVersion: client.authentication.k8s.io/v1beta1
      command: gke-gcloud-auth-plugin
      args:
        - --project=${project_id}
        - --location=${region}
        - ${cluster_name}