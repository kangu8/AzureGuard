<h1 align="center">AzureGuard</h1>

<p align="center"><a href="README.md">Español</a> | <strong>English</strong></p>

<p align="center"><strong>Microsoft Azure · Cloud Infrastructure & Identity Security Lab</strong></p>

<p align="center">
  <img src="https://img.shields.io/badge/Microsoft_Azure-0078D4?style=flat-square&logo=microsoftazure&logoColor=white" alt="Microsoft Azure">
  <img src="https://img.shields.io/badge/Microsoft_Entra_ID-0078D4?style=flat-square" alt="Microsoft Entra ID">
  <img src="https://img.shields.io/badge/Windows_Server-2022-0078D4?style=flat-square" alt="Windows Server 2022">
  <img src="https://img.shields.io/badge/IaC-Bicep-5C2D91?style=flat-square" alt="Bicep">
  <img src="https://img.shields.io/badge/Region-Spain_Central-0078D4?style=flat-square" alt="Spain Central">
</p>

<p align="center">
  <a href="#architecture">Architecture</a> ·
  <a href="#implementation">Implementation</a> ·
  <a href="#security-validation">Security validation</a> ·
  <a href="#infrastructure-as-code">IaC</a> ·
  <a href="#documentation">Documentation</a>
</p>

## Overview

AzureGuard is a hands-on Azure administration and security lab that simulates a small corporate IT environment. I built the infrastructure through the Azure portal, configured identity and network controls, and tested access restrictions using separate user accounts and Azure Network Watcher.

The project focuses on **least privilege, network segmentation, private compute, auditability and cost control**. A refactored Bicep template is included to make the core infrastructure reproducible.

| Environment | Configuration |
| --- | --- |
| Cloud region | Spain Central (`spaincentral`) |
| Resource group | `rg-azureguard` |
| Compute | Windows Server 2022 Datacenter Gen2 · Standard D2s v5 · 2 vCPU / 8 GiB |
| Virtual network | `10.10.0.0/16` |
| Public IP on server | None |
| Identity model | 3 test accounts, 3 security groups, resource-group-scoped RBAC |
| Validation | 7 manual network and access-control checks |
| Automation | Bicep, Azure CLI and PowerShell |

## Architecture

```mermaid
flowchart TD
    subgraph IAM["Identity & access — Microsoft Entra ID"]
        A["IT Admins / Contributor"]
        S["IT Support / Reader"]
        E["Employees / no lab role"]
    end
    subgraph RG["rg-azureguard — Spain Central"]
        P["Azure Policy / no public IP on NICs"]
        subgraph VNET["vnet-azureguard · 10.10.0.0/16"]
            M["Management subnet · 10.10.1.0/24"]
            MN["nsg-management"]
            N["Servers subnet · 10.10.2.0/24"]
            SN["nsg-servers"]
            VM["Windows Server 2022 · 10.10.2.4 · no public IP"]
            D["Unused default subnet · 10.10.0.0/24"]
            M --- MN
            N --- SN
            SN --- VM
            M -. "RDP 3389 permitted by rule" .-> SN
        end
        MON["Azure Monitor"]
        LOG["Activity Log"]
        VM --> MON
    end
    A -->|"Manage resources"| RG
    S -->|"Read only"| RG
    E -. "No assigned lab access" .-> RG
    P -. "NIC configuration restriction" .-> VM
```

The management subnet is reserved for administration; no client VM was deployed there. The unused default subnet is retained from the export and has no NSG.

## Implementation

| Domain | Implemented controls |
| --- | --- |
| Identity & lifecycle | Entra ID users and security groups, MFA sign-in, employee offboarding |
| Authorization | Contributor and Reader roles scoped to the lab resource group |
| Networking | VNet segmentation, private subnets, subnet-level NSGs, explicit inbound deny |
| Compute | Private Windows Server VM, Trusted Launch, Secure Boot, vTPM, system-assigned managed identity |
| Observability | VM platform metrics, Azure Activity Log, Entra sign-in logs |
| Governance | Built-in policy assignment restricting public IPs on NICs |
| FinOps | Subscription-level monthly USD 10 budget with actual and forecast thresholds |
| Infrastructure as Code | Core Bicep template compiled locally; live deployment not tested |

### Private Windows Server

The server is deployed without a public IP address. Its network interface is attached to the servers subnet and inherits its NSG restrictions.

<p align="center">
  <img src="screenshots/10-virtual-machine-overview.png" width="820" alt="Windows Server VM overview showing private IP and no public IP">
  <br><em>Azure virtual machine configuration and network details.</em>
</p>

### Network segmentation

| NSG | Priority | Source | Destination port | Action |
| --- | ---: | --- | --- | --- |
| nsg-management | 100 | Any | Any | Deny |
| nsg-servers | 100 | Management subnet | TCP 3389 | Allow |
| nsg-servers | 200 | Any | Any | Deny |

<p align="center">
  <img src="screenshots/08-nsg-servers-rules.png" width="950" alt="Server NSG rules permitting management RDP and denying other inbound traffic">
  <br><em>Custom inbound rules on the servers NSG.</em>
</p>

### Identity and access control

| Security group | Test identity | Azure RBAC role | Scope |
| --- | --- | --- | --- |
| SG-IT-Admins | admin-lab | Contributor | Lab resource group |
| SG-IT-Support | soporte-lab | Reader | Lab resource group |
| SG-Employees | empleado-lab | No lab role | None |

Permissions are assigned to groups rather than directly to users. The test Contributor can manage resources but cannot grant Azure RBAC roles.

## Security validation

### 1. Network Watcher — IP flow verify

| Test | Source | Destination | Result |
| --- | --- | --- | --- |
| Management RDP | 10.10.1.10 | TCP 3389 | Allowed |
| External RDP (simulated) | 203.0.113.10 | TCP 3389 | Denied |
| Management SMB | 10.10.1.10 | TCP 445 | Denied |

<table>
  <tr>
    <th width="50%">Authorized RDP rule</th>
    <th width="50%">Unauthorized RDP rule</th>
  </tr>
  <tr>
    <td><img src="screenshots/13-ip-flow-allowed.png" alt="Network Watcher allowed by Allow-RDP-Management"></td>
    <td><img src="screenshots/14-ip-flow-denied.png" alt="Network Watcher denied by Deny-All-Inbound"></td>
  </tr>
</table>

[View the SMB denial evidence](screenshots/15-ip-flow-smb-denied.png).

IP flow verify evaluates network rules, not live connectivity or the Windows firewall. The external address is reserved for documentation, and the management source is simulated.

### 2. RBAC — interactive authorization tests

| Test | Expected | Observed |
| --- | --- | --- |
| Reader lists lab resources | Allow | Pass |
| Reader changes resource group tags | Deny | Pass |
| Contributor changes resource group tags | Allow | Pass |
| Employee accesses lab resources | Deny | Pass |

<table>
  <tr>
    <th width="50%">Reader — tag change failed</th>
    <th width="50%">Contributor — tag change succeeded</th>
  </tr>
  <tr>
    <td align="center"><img src="screenshots/16-rbac-reader-allowed.png" alt="Reader tag assignment failed notification"></td>
    <td align="center"><img src="screenshots/17-rbac-contributor-allowed.png" alt="Contributor successfully assigned a tag"></td>
  </tr>
</table>

The Reader screenshot shows the failed tag operation (despite its original filename); the detailed authorization error code was not captured. The Reader resource-listing result was observed during the lab. See the [employee access evidence](screenshots/18-rbac-employee-denied.png).

### 3. Governance and cost control

A built-in policy restricting public IP associations on network interfaces was assigned to the lab resource group. The assignment is visible in the portal; a live policy-denied deployment has not been tested.

<p align="center">
  <img src="screenshots/21-azure-policy.png" width="850" alt="Azure Policy assignment prohibiting public IPs on network interfaces">
  <br><em>Resource-group-scoped Azure Policy assignment.</em>
</p>

A monthly subscription budget of **USD 10** was configured with actual-cost thresholds at 50%, 80% and 100%, plus a 100% forecast threshold. [View budget configuration](screenshots/23-cost-management-budget.png).

Monitoring and audit coverage includes [VM platform metrics](screenshots/11-azure-monitor-metrics.png), resource-group Activity Log and Entra authentication logs.

## Infrastructure as Code

The core infrastructure is described in a refactored Bicep template, with example parameters and secure password input.

```powershell
az bicep build --file infrastructure/main.bicep
```

<p align="center">
  <img src="screenshots/22-bicep-infrastructure.png" width="600" alt="Azure CLI Bicep build command completed without errors">
  <br><em>Successful local Bicep compilation.</em>
</p>

Compilation does not provision resources. The template covers the core network and VM, not Entra directory objects, RBAC assignments, policies, budgets or all monitoring configuration. A live IaC deployment has not been validated. Read-only inventory scripts are included but have not been tested against the live subscription.

## Documentation

| Guide | Description |
| --- | --- |
| [Deployment](docs/deployment.md) | Resource configuration and manual deployment |
| [Identity management](docs/identity.md) | Entra ID, RBAC, MFA and offboarding |
| [Security testing](docs/security-testing.md) | NSG rules and manual validation |
| [Operations & FinOps](docs/operations.md) | Monitoring, governance, budget and cleanup |
| [Bicep guide](infrastructure/README.md) | Template scope and local compilation |
| [Evidence gallery](screenshots/) | Azure portal screenshots and test results |

```text
AzureGuard/
├── docs/             # Technical documentation
├── infrastructure/   # Bicep and example parameters
├── scripts/          # Azure CLI and PowerShell inventory helpers
├── screenshots/      # Implementation and validation evidence
└── README.md
```

## Limitations and future work

- No public IP, Bastion, NAT Gateway or live RDP session; the management subnet contains no client VM.
- Private subnets lack explicit internet egress, which can limit updates and guest-management operations.
- The unused default subnet has no NSG; keep it empty or secure it before use.
- Policy enforcement through a denied deployment, end-to-end connectivity and live Bicep deployment remain untested.
- Future extensions: hybrid AD/Entra integration, Intune and automated governance and testing.

## Cost and security considerations

This is a personal lab, not production infrastructure. Keep the trial spending limit enabled, deallocate the VM when idle and remove unused resources when finished. Budgets send notifications; they do not stop resources. Never commit credentials, raw portal exports, personal email addresses, public IPs or unredacted screenshots.

---

<p align="center"><strong>AzureGuard</strong> · Cloud administration, identity security and infrastructure as code</p>
