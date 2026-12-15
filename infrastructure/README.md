# AzureGuard — Infrastructure as Code

This Bicep template is a refactored representation of the core infrastructure originally deployed manually in Azure, Spain Central. The original deployment is not evidence that the refactored template has been deployed or validated.

## Scope

- VNet `10.10.0.0/16`, with management and server subnets and the original unused default subnet; default outbound access disabled on all three.
- Two subnet NSGs; RDP allowed only from the management address range into the server subnet, followed by an explicit inbound deny. Management denies new inbound connections. Default outbound NSG rules are unchanged.
- Windows Server 2022 Gen2 VM, private NIC, system-assigned managed identity, Trusted Launch, Secure Boot, vTPM and boot diagnostics. VM size, zone and disk type defaults reflect the portal export.
- No public IP, NAT Gateway or Bastion. No interactive access path or explicit internet egress is provided. Guest updates and certain management functions may therefore be limited. The management subnet has no deployed client. The unused default subnet has no NSG and should not host workloads without additional controls.

The template does **not** recreate Entra users/groups, MFA, RBAC assignments, Azure Policy, budgets, auto-shutdown, action groups, alerts, data collection rules or external monitoring workspaces. Those are separately configured or documented. Basic VM platform metrics and Activity Log are provided by Azure. Resource group creation is outside this resource-group-scoped template. The template uses fresh NIC/computer names and avoids reusing the existing OS disk. Accelerated networking is left at its default rather than forced on. API versions are explicit; verify SKU, image and zone availability before any deployment.

## Validation (PowerShell)

From the repository root:

```powershell
az bicep install
az bicep build --file infrastructure/main.bicep --stdout
```

Optional server-side validation using a dedicated empty resource group that already exists (replace the name). Sign in with an authorized account; enter a new strong local VM password when prompted. Never put it in a committed file. If prompted for authentication, follow your organization's MFA requirements.

```powershell
az login
az deployment group validate --resource-group rg-azureguard-iac-test --template-file infrastructure/main.bicep --parameters '@infrastructure/parameters.example.json'
az deployment group what-if --resource-group rg-azureguard-iac-test --template-file infrastructure/main.bicep --parameters '@infrastructure/parameters.example.json'
```

These are validation/preview commands, not deployment commands. The separate group is intentional; this is not an in-place migration of the existing VM. Do not use `az deployment group create` unless you deliberately want to provision billable infrastructure. The compiler and live Azure validation were not available during this refactor; record results only after running the checks yourself.
