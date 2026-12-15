# Manual deployment

The original lab was deployed using Azure Portal in Spain Central (`spaincentral`).

1. Create `rg-azureguard` with project and environment tags.
2. Create the Entra accounts, security groups and scoped RBAC assignments described in [identity management](identity.md).
3. Create `vnet-azureguard` (`10.10.0.0/16`) with `snet-management` (`10.10.1.0/24`) and `snet-servers` (`10.10.2.0/24`). The original export also contains an unused `default` subnet (`10.10.0.0/24`). Default outbound access is disabled. Do not deploy workloads to the unused subnet without securing it.
4. Create `nsg-management` and `nsg-servers`, then associate them with their respective subnets. See [security testing](security-testing.md) for rule details.
5. Create `vm-azureguard-srv01`: Windows Server 2022 Datacenter Gen2, `Standard_D2s_v5`, zone 1, Standard SSD ZRS, Trusted Launch with Secure Boot and vTPM, system-assigned managed identity, private NIC in `snet-servers`, no public IP. The original private IP was `10.10.2.4`; dynamic allocation may change on another deployment.
6. Inspect platform metrics, Activity Log and Network Watcher. No guest monitoring agent is required for basic platform metrics.
7. Complete the governance and cost steps in [operations](operations.md).

## Bicep alternative

The refactored template is intended for a separate, empty resource group. Compile locally first. Review regional availability, permissions, password handling and charges before considering deployment. See [infrastructure guide](../infrastructure/README.md). No template-based deployment was performed during the original manual lab.
