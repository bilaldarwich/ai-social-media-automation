# AI Social Media Automation

**Workflow infrastructure • service health checks • operational reliability**

A selected component from a multi-agent content operations environment integrating Hermes Agent and the upstream Postiz publishing platform. The repository focuses on original operations engineering, rather than reproducing the third-party publishing application.

## Problem

Automated publishing depends on healthy background workers and accessible services. A container reported as running does not necessarily mean its application processes or HTTP endpoints are working.

## Solution

The included Bash probe checks the container state, verifies backend/frontend/orchestrator process status, falls back to the host-side process table when PM2 is unavailable, and tests two loopback HTTP endpoints inside the container.

```mermaid
flowchart TD
    A[Check container state] -->|running| B[Read PM2 process status]
    A -->|not running| F[Unhealthy]
    B -->|healthy| D[Check frontend and backend HTTP responses]
    B -->|unavailable or incomplete| C[Fallback to Docker process table]
    C -->|expected processes| D
    C -->|missing process| F
    D -->|both respond below HTTP 500| E[Healthy]
    D -->|timeout or failure| F
```

The broader project also includes staged backup packaging, encrypted remote backups, checksum verification and gated recovery. Those production implementations are not included.

## Run locally without Docker

Requires Python 3.10+, Bash and standard Linux command-line utilities. The tests inject a fake Docker executable; no actual container, social account or network endpoint is accessed.

```bash
bash -n scripts/postiz-probe.sh
python -m unittest discover -s tests -v
```

## Test cases

| Scenario | Expected result |
| --- | --- |
| Running container, required processes and responsive ports | Healthy |
| PM2 unavailable, process-table fallback succeeds | Healthy |
| Required process missing | Unhealthy |
| Container stopped | Unhealthy |
| Application port unreachable | Unhealthy |

## Evidence and limitations

Historical deployment records report a passing cold-reboot acceptance check and a verified backup upload. A separate observation showed that service health alone did not guarantee Temporal worker availability. The provided probe is intentionally narrower: it checks processes and HTTP responses, **not** queue health, publishing authorization, successful publishing, or backup integrity. HTTP responses below 500 are considered responsive, including 4xx; this is not an authenticated or full semantic health test.

The supplied sample is read-only in normal use. No recovery or publication command is included. No credentials, domain names, account identifiers, live endpoints, data or production deployment configuration are shipped.

**Integration attribution:** Postiz and the other runtime components are upstream software. My contribution is the deployment/monitoring and operational reliability layer around them.

## Technology

Bash · Python · Docker · PM2 · Node.js · Postiz · Temporal · Linux/WSL
