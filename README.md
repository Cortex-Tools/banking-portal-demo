# Online Banking Portal (demo)

Deliberately vulnerable demo application for Cortex Cloud demos: code-to-cloud lineage,
urgency and SCA reachability, ServiceNow CMDB business context.

* `src/` uses express, ejs, lodash (`template`), jsonwebtoken and axios -> expected **REACHABLE**.
* `minimist`, `moment` and `node-forge` are declared but never imported -> expected **NO_USAGE_FOUND**.
* User input never reaches the vulnerable functions: the vulnerabilities are present, not exploitable through the API.
* `Dockerfile` uses an end-of-life Node 16 base image (OS vulnerabilities).
* CI: `.github/workflows/build-scan-push.yml` builds, scans with Cortex CLI (when the `CORTEX_API_*` secrets are set) and pushes to Google Artifact Registry (keyless auth via Workload Identity Federation).
* Runtime: GCE VM running `deploy/startup.sh` (pulls the latest image every 5 minutes, port 80).

**Do not use outside demos.**
