# Pathnex EKS | Multi-stage GitHub Actions lab

Follow an API from a Python test to a running Kubernetes service. Open **Actions → Deploy the EKS lab** and select a job to see its commands. Expand each Terraform component to inspect its plan, approval and result.

This is an independent lab in Mumbai (`ap-south-1`). It creates `pathnex-eks-stages` and a Spot node group called `pathnex-stages-ng`. A second running cluster incurs additional AWS charges. Use a dedicated student account with a default VPC and available subnets in at least two availability zones. Each student should use their own AWS account and fork.

## Pipeline map

```mermaid
flowchart TD
  T[Python tests] & V[Terraform and Helm checks] & S[Source scan] --> I[AWS identity]
  I --> B[Docker build] --> X[Image scan] --> P[Publish to GHCR]
  P --> R[IAM roles] --> C[EKS cluster] --> N[Node group]
  N --> A[EKS add-ons] --> U[Kubernetes access] --> K[Verify cluster]
  K --> D[Deploy API] --> H[Verify API]
  H --> E[Expose API]
  H --> M[Deploy Prometheus] --> Q[Verify Prometheus]
  Q --> G[Deploy Grafana] --> F[Verify Grafana] --> L[Expose Grafana]
  E & L --> Z[Smoke tests] --> Y[Summary]
```

- [Deploy](.github/workflows/deploy.yml) runs checks on pull requests. Pushes to protected main deploy automatically. Manual runs offer **identity** or **deploy**. Trivy findings are advisory. Review the reports before approving changes.
- [Infrastructure](.github/workflows/infrastructure.yml) runs separately for each of the five Terraform directories. Each plan runs after its dependencies exist. Each changed component waits for its environment approval when configured. Unchanged components skip apply. No Terraform targets are used.
- [Destroy](.github/workflows/destroy.yml) runs manually and shares a concurrency group with deploy. Avoid pushing to main while tearing down the lab.

## First setup

1. Create a new empty GitHub repository or fork this lab. Keep deployment credentials out of the source tree. Enable Actions and protect `main`. Restrict who can merge changes to code and workflows. On an unprotected branch only checks run.
2. Under **Settings → Environments**, create **apply** and **destroy**. Restrict both to branch `main` and configure required reviewers before granting AWS permissions. For a solo lab allow self-review. Without required reviewers GitHub can apply changes immediately.
3. Create or reuse a private, versioned S3 bucket with public access blocked. Use a dedicated IAM role for this repository. Use the AWS IAM OIDC provider `token.actions.githubusercontent.com` with audience `sts.amazonaws.com`.
4. Make local copies of [trust.json](setup/trust.json) and [permissions.json](setup/permissions.json) outside the repo. Replace `ACCOUNT_ID` with your AWS account number and `STATE_BUCKET` with the bucket name. Replace `REPOSITORY_SUBJECT` with your GitHub OIDC repository identifier. For immutable subjects use `OWNER@OWNER_ID/REPO@REPO_ID`. Legacy subjects use `OWNER/REPO`. Get the IDs for a public repository with the command below.
5. In IAM create a role using the customized trust document as the custom trust policy. Review and attach the customized permissions document as an inline policy. It grants provisioning permissions to the trusted main branch as well as the approval environments. Protect main carefully. Use the same role for creation, deployment and cleanup so Kubernetes recognizes the cluster creator.
6. Set the following under **Settings → Secrets and variables → Actions**. Give the repository permission to publish GHCR packages. The workflow pushes via the built-in GitHub token.

```sh
curl -fsSL https://api.github.com/repos/OWNER/REPO |
  jq -r '"\(.owner.login)@\(.owner.id)/\(.name)@\(.id)"'
```

| Type | Name | Value |
|---|---|---|
| Variable | AWS_ROLE_ARN | New GitHub Actions IAM role ARN |
| Variable | TF_STATE_BUCKET | Private bucket name |
| Variable | TF_STATE_REGION | Bucket region if different from ap-south-1 |
| Variable | LAB_VIEWER_ARN | Optional existing IAM user or role ARN for read-only Kubernetes access. Omit the creator role here. |
| Variable | PATHNEX_APP_SOURCE_CIDR | Optional allowed IPv4 network for TCP 30081 |
| Variable | PATHNEX_GRAFANA_SOURCE_CIDR | Optional allowed IPv4 network for TCP 30080 |
| Secret | PATHNEX_REGISTRY_USER | GitHub username with package read access |
| Secret | PATHNEX_REGISTRY_TOKEN | Classic PAT with read:packages for Kubernetes pulls |

The EKS API accepts authenticated connections over a public endpoint to support GitHub-hosted runners. NodePort ingress defaults to the VPC CIDR. Keep HTTP access private. The app image is shared as a one-day GitHub artifact between build, scan and publish. Anyone with repository read access can read artifacts and logs. Never bake secrets into the image or print them in Terraform output.

## Run and observe

1. On protected main, manually run **Deploy the EKS lab → identity**. Verify the AWS account before continuing.
2. Run **deploy**. Review each component plan before choosing **Review deployments → apply → Approve and deploy**. The worker group can take several minutes. If a partial apply fails, fix the error and start a fresh deployment so Terraform refreshes the affected state.
3. The application deploys by image digest. The Prometheus stack installs dashboards with bundled Grafana disabled. A separate Grafana release loads those dashboards and connects to the Prometheus service. The smoke job checks API readiness and Grafana database health through the Kubernetes API.
4. With the optional viewer configured, authenticate locally as that principal and check the workloads.

```sh
aws eks update-kubeconfig --region ap-south-1 --name pathnex-eks-stages
kubectl get pods -n pathnex
kubectl get pods -n pathnex-monitoring
```

From a reachable VPC host use the worker address on ports 30081 (API) and 30080 (Grafana). An authorized cluster operator can also port-forward the services in separate terminals and retrieve the admin password privately. The optional viewer does not grant secret access.

```sh
kubectl -n pathnex port-forward svc/pathnex 8080:80
kubectl -n pathnex-monitoring port-forward svc/lab-grafana 3000:80
kubectl -n pathnex-monitoring get secret lab-grafana -o jsonpath='{.data.admin-password}' | base64 -d
```

Visit http://localhost:8080/healthz and http://localhost:3000 after starting the forwards.

## State and cleanup

Each component has its own encrypted S3 state at `pathnex/stages/state/<component>/terraform.tfstate` with native locking. Reviewed plans and provider lock files travel through `pathnex/stages/plans/<run>/<attempt>/` with a checksum. Do not migrate the other lab's state. Without a lifecycle rule, plan archives and their older versions remain until manually removed. Keep cleanup limited to the plans prefix.

Run **Destroy the EKS lab** on main and type `pathnex-eks-stages`. Approve cleanup and each changed destroy plan. The workflow checks state ownership, load balancers and ingresses before uninstalling Grafana, Prometheus and the API. It removes access, add-ons, nodes, cluster and IAM roles in reverse order. It leaves the backend bucket, GitHub role, OIDC provider and images intact. A later push to protected main can recreate the lab.

## Local checks

Run `bash ci/check.sh` with Python 3, Helm, jq and Terraform installed. Run `actionlint` from the repo root to validate the workflows. Terraform initialization for these checks disables the backend.
