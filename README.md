# Azure PaaS Secure Baseline & Bicep Guardrail Pipeline

Secure-by-default Azure Bicep modules for mission-critical PaaS resources, paired with an Azure DevOps pipeline that enforces security guardrails via **PSRule for Azure** before any deployment reaches production.

Built to demonstrate secure delivery, policy-as-code, and NIST 800-53 alignment for public sector Azure workloads.

---

## Why This Project Exists

Public sector Azure platforms (health, human services, benefits systems) require more than "it deploys" — they require "it deploys **securely, audibly, and compliantly**." This repository proves that security can be embedded directly into the CI/CD pipeline as a hard gate, not a post-deployment afterthought.

Every module in this repo is designed to:
- Eliminate public internet exposure by default
- Enforce mTLS, private endpoints, and RBAC over access policies
- Stream diagnostic logs to Sentinel for detection coverage
- Fail the build automatically when CIS or NIST 800-53 controls are violated

---

## Architecture Overview

```mermaid
flowchart LR
    Dev[Developer Push] --> ADO[Azure DevOps Pipeline]
    ADO --> PSRule{PSRule for Azure<br/>Security Gate}
    PSRule -- Pass --> Deploy[Deploy to Azure]
    PSRule -- Fail --> Block[Block PR<br/>Report SARIF]
    
    Deploy --> APIM[APIM with mTLS]
    Deploy --> Cosmos[Cosmos DB<br/>Private Endpoint Only]
    Deploy --> KV[Key Vault<br/>Purge Protection + CMK]
    
    APIM --> LA[Log Analytics Workspace]
    Cosmos --> LA
    KV --> LA
    LA --> Sentinel[Microsoft Sentinel]
```

---

## What Is Included

### Bicep Modules (`/bicep/modules/`)

| Module | Security Controls Enforced |
|---|---|
| `apim-mtls.bicep` | mTLS client certificate validation, TLS 1.2+ only, disabled legacy protocols, system-assigned managed identity, diagnostic logging to Sentinel |
| `cosmos-private.bicep` | Public network access disabled, private endpoint only, private DNS integration, diagnostic logging |
| `keyvault-secure.bicep` | Soft-delete enabled (90 days), purge protection enabled, public network access disabled, RBAC authorization (not access policies), premium SKU, private endpoint, diagnostic logging |

### CI/CD Pipeline (`/pipelines/`)

- `azure-pipeline-security-gate.yml` — Azure DevOps YAML pipeline that:
  - Installs the latest PSRule for Azure module
  - Scans all Bicep templates against the `Azure.All` baseline
  - Publishes SARIF results as a build artifact
  - **Fails the build** on any security violation before deployment

### PSRule Configuration (`/psrule/`)

- `ps-rule.yaml` — Custom baseline and rule overrides tuned for public sector workloads

---

## Compliance Mapping (NIST 800-53)

| Control | Family | Implementation in This Repo |
|---|---|---|
| **SC-7** | Boundary Protection | Cosmos DB and Key Vault deployed with public network access disabled; all traffic routed through private endpoints |
| **SC-8** | Transmission Confidentiality & Integrity | APIM enforces mTLS and disables TLS 1.0/1.1/SSL 3.0 |
| **SC-12** | Cryptographic Key Establishment & Management | Key Vault uses premium SKU with customer-managed keys and purge protection |
| **SC-28** | Protection of Information at Rest | Key Vault soft-delete + purge protection prevents accidental or malicious key loss |
| **AC-3** | Access Enforcement | Key Vault uses RBAC authorization (Entra ID) instead of legacy access policies |
| **AU-2** | Event Logging | All three modules ship with diagnostic settings streaming to Log Analytics / Sentinel |
| **AU-6** | Audit Review, Analysis, and Reporting | Logs are structured for Sentinel analytics rules and workbooks |

---

## Repository Structure

```text
azure-paas-secure-baseline-bicep/
├── bicep/
│   ├── main.bicep                      # Orchestration template
│   └── modules/
│       ├── apim-mtls.bicep             # APIM with mTLS + diagnostics
│       ├── cosmos-private.bicep        # Cosmos DB with private endpoint
│       └── keyvault-secure.bicep       # Key Vault with maximum controls
├── pipelines/
│   └── azure-pipeline-security-gate.yml
├── psrule/
│   └── ps-rule.yaml
├── docs/
│   └── architecture.md
├── .gitignore
└── README.md
```

---

## Prerequisites

- Azure subscription (free tier is sufficient for validation)
- Azure CLI (`az`) installed locally, or an Azure DevOps organization
- PowerShell 7+ (for local PSRule execution)
- A Log Analytics Workspace (for diagnostic settings)
- A virtual network with a dedicated subnet for private endpoints

---

## How to Run Locally

### 1. Validate the Bicep templates

```bash
az deployment group validate \
  --resource-group my-rg \
  --template-file bicep/main.bicep \
  --parameters @bicep/parameters.json
```

### 2. Run PSRule locally (same gate as the pipeline)

```powershell
Install-Module -Name PSRule.Rules.Azure -Force
Assert-PSRule -InputPath bicep/ -Module PSRule.Rules.Azure -Baseline Azure.All
```

Any violation will fail the assertion and print the specific rule, resource, and NIST/CIS reference.

---

## How to Run the Azure DevOps Pipeline

1. Import this repository into an Azure DevOps project.
2. Create a service connection to your Azure subscription.
3. Queue the `azure-pipeline-security-gate.yml` pipeline.
4. Review the SARIF artifact under **Build > Artifacts > SecurityScanResults**.
5. Any failed rule blocks deployment — no exceptions.

---

## What This Proves to a Hiring Panel

- **Secure delivery is a first-class concern**, not a checklist item reviewed after deployment.
- **Bicep is a first-class IaC language**, not just a Terraform afterthought.
- **Policy-as-code is enforced at the PR level**, shifting security left into the developer workflow.
- **PaaS resources are designed for public sector workloads** — private by default, logged to Sentinel, mapped to NIST 800-53.
- **Compliance evidence is generated automatically**, supporting OCS Security Design Reviews and CMS system security plans.

---

## Future Enhancements

- Add Azure Policy custom initiative deployment alongside PSRule
- Extend modules to App Service, Application Gateway/WAF, and Container Apps
- Integrate Defender for Cloud secure score validation into the pipeline
- Add Bicep unit tests with `az bicep build` and assertion files

---
