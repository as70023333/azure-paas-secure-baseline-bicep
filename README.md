# Azure PaaS Secure Baseline & Bicep Guardrail Pipeline

This repository provides secure-by-default Azure Bicep modules for critical PaaS resources, paired with an Azure DevOps pipeline that enforces security guardrails before deployment. 

## Architecture & Security Controls
- **API Management (APIM):** Configured with mutual TLS (mTLS) for client certificate validation, preventing unauthorized API access.
- **Cosmos DB:** Deployed with public network access disabled, routed exclusively through a Private Endpoint to ensure data remains within the trusted network boundary.
- **Key Vault:** Enforced with soft-delete and purge protection enabled, utilizing Customer-Managed Keys (CMK) for data at rest encryption.

## CI/CD Security Guardrails
The Azure DevOps pipeline utilizes **PSRule for Azure** to scan all Bicep templates against built-in and custom rules aligned with **CIS Benchmarks** and **NIST 800-53**. If a template violates a security control (e.g., public access enabled), the pipeline fails, preventing insecure deployments.

## Compliance Mapping
| Control | Implementation |
|---------|----------------|
| NIST 800-53 SC-8 (Transmission Confidentiality) | APIM mTLS enforcement |
| NIST 800-53 SC-7 (Boundary Protection) | Cosmos DB Private Endpoints, Public Network Access = Disabled |
| NIST 800-53 SC-28 (Protection of Information at Rest) | Key Vault Purge Protection + CMK |

## Getting Started
1. Fork this repository.
2. Connect to your Azure DevOps project.
3. Run the `azure-pipeline-security-gate.yml` pipeline to validate the Bicep modules.

## What These Modules Do
1. APIM with mTLS: You understand mutual TLS for client certificate validation, which is explicitly mentioned in the JD.
2. Key Vault with Private Endpoints: You can isolate PaaS resources to prevent public internet exposure (NIST SC-7).
3. Diagnostic Settings to Log Analytics: You know how to send logs to Sentinel for detection (JD: "Onboard data connectors").
4. Managed Identities: You use system-assigned managed identities instead of secrets (JD: "managed identities").
5. RBAC Authorization: You enforce least privilege using Entra ID RBAC instead of legacy access policies.
6. Soft-Delete and Purge Protection: You prevent accidental data loss (NIST SC-28).

Next Steps
    Test the deployment locally using az deployment group validate or push to Azure DevOps and run the pipeline.
