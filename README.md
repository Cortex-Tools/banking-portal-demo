# Online Banking Portal (demo)

Deliberately vulnerable demo application for Cortex Cloud demos: code-to-cloud lineage,
urgency and SCA reachability, ServiceNow CMDB business context.

* `src/` uses express, ejs, lodash (`template`), jsonwebtoken and axios -> expected **REACHABLE**.
* `minimist`, `moment` and `node-forge` are declared but never imported -> expected **NO_USAGE_FOUND**.
* User input never reaches the vulnerable functions: the vulnerabilities are present, not exploitable through the API.
* `Dockerfile` uses an end-of-life Node 16 base image (OS vulnerabilities).
* CI: `.github/workflows/build-scan-push.yml` builds, scans with Cortex CLI (when the `CORTEX_API_*` secrets are set) and pushes to Google Artifact Registry (keyless auth via Workload Identity Federation).
* Runtime: GCE VM started with `deploy/startup.sh.tftpl` (pulls the latest image every 5 minutes, port 80).
* Infrastructure: `terraform/` (Artifact Registry, keyless GitHub OIDC identity, VPC, firewall, static IP, VM).
  Every resource carries a `yor_trace` label so Cortex links the cloud asset back to this code (IaC code-to-cloud).
  The pipeline reads the project from repository variables `GCP_PROJECT_ID`, `GCP_PROJECT_NUMBER`, `GCP_REGION`.

## Rebuild in a new GCP project

Lab projects are short-lived. To recreate the whole demo:

```
terraform -chdir=terraform init && terraform -chdir=terraform apply -var project_id=<new-project>
gh variable set GCP_PROJECT_ID / GCP_PROJECT_NUMBER / GCP_REGION   # values from terraform output
gh workflow run build-scan-push.yml
```
Then onboard the project in Cortex and update the CMDB CI correlation id (automated by the maintainer's rebuild tool).

**Do not use outside demos.**
