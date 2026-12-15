# AzureGuard

**Secure Azure infrastructure and identity management lab**

AzureGuard is a hands-on cloud administration and security lab built in Microsoft Azure. It simulates a small corporate environment, combining identity lifecycle management, role-based access control, private Windows Server infrastructure, network security and operational monitoring.

## Architecture

```mermaid
flowchart TD
  Entra[Microsoft Entra ID] --> A[SG-IT-Admins / Contributor]
  Entra --> S[SG-IT-Support / Reader]
  Entra --> E[SG-Employees / no Azure role]
  A --> RG[rg-azureguard / Spain Central]
  S --> RG
  RG --> VNET[Virtual network 10.10.0.0/16]
  VNET --> M[Management subnet 10.10.1.0/24]
  VNET --> N[Servers subnet 10.10.2.0/24]
  VNET --> D[Unused default subnet 10.10.0.0/24]
  M --> MN[NSG: deny new inbound traffic]
  N --> SN[NSG: allow management RDP, deny other inbound]
  SN --> VM[Private Windows Server 2022 VM]
  M -. permitted RDP flow; no client deployed .-> SN
  VM --> MON[Azure Monitor / platform metrics]
  RG --> LOG[Azure Activity Log]
```

## Implementation

| Area | Implementation |
| --- | --- |
| Identity | Three test accounts, assigned security groups, MFA sign-in, employee offboarding |
| Authorization | Contributor and Reader roles scoped to the lab resource group; employee has no lab role |
| Networking | VNet, private subnets, subnet-level NSGs, explicit inbound deny |
| Compute | Windows Server 2022 Datacenter Gen2, D2s v5, Trusted Launch, Secure Boot, vTPM, system-assigned managed identity |
| Monitoring | VM platform metrics, Azure Activity Log, Entra sign-in logs |
| Security testing | Network Watcher IP flow verify; interactive RBAC tests |
| Infrastructure as code | Refactored Bicep template for the core network and VM; local compilation reported, no IaC deployment performed |
| Governance | Public-IP NIC deny policy planned/configuration to confirm; subscription-level budget created |

## Security validation

The lab was tested using Azure Network Watcher and separate Entra test accounts. The table records the reported results of the manual lab, not automated test output from this repository.

| Test | Expected | Reported result |
| --- | --- | --- |
| TCP 3389 from management subnet | Allow | Pass |
| TCP 3389 from simulated external address | Deny | Pass |
| TCP 445 from management subnet | Deny | Pass |
| Reader: list lab resources | Allow | Pass |
| Reader: change resource group tags | Deny | Pass (no retained screenshot) |
| Contributor: change resource group tags | Allow | Pass |
| Employee: access lab resources | Deny | Pass |

IP flow verify evaluates network security rules; it does not demonstrate a live RDP session or operating-system firewall behavior.

## Repository structure

```text
.
├── infrastructure/   # Bicep template, example parameters and validation guide
├── docs/             # Architecture, identity, security testing, operations
├── scripts/          # Read-only Azure CLI and PowerShell inventory helpers
├── screenshots/      # Evidence index; add redacted screenshots locally
└── README.md
```

## Reproduce or inspect the lab

See [deployment guide](docs/deployment.md), [identity management](docs/identity.md), [security testing](docs/security-testing.md) and [operations and cost management](docs/operations.md). The [Bicep guide](infrastructure/README.md) explains the template scope and local compilation.

```powershell
az bicep build --file infrastructure/main.bicep
```

This compiles locally and does not provision resources. The Bicep template does not reproduce directory objects, role assignments, governance policies, budgets or all monitoring configuration. The inventory scripts are optional and have not been executed against the live subscription as part of this package.

## Limitations and future work

- No public IP, Bastion, NAT Gateway or live RDP session; the management subnet has no client VM.
- Private subnets lack explicit internet egress, which can limit updates and guest-management operations.
- The unused default subnet is retained from the export and has no NSG; keep it empty or secure it before use.
- Azure Policy enforcement testing and live Bicep deployment validation are not evidenced here.
- Future work: hybrid AD/Entra integration, Intune, automated governance and end-to-end connectivity testing.

## Cost and security notes

This is a personal lab, not production infrastructure. Keep the trial spending limit enabled, deallocate the VM when idle and remove unused resources when finished. Budgets notify; they do not stop resources. Never commit passwords, tokens, raw portal exports, public IPs, personal email addresses or unredacted screenshots.
