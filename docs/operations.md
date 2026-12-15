# Operations, governance and FinOps

## Monitoring

Review VM platform metrics (CPU, availability, network and disk metrics as applicable), resource group Activity Log and Entra sign-in logs. The original resource export contains monitoring-related resources; the refactored core template does not recreate advanced monitoring or alerting.

## Governance

The intended built-in Azure Policy is `Network interfaces should not have public IPs`, assigned at `rg-azureguard` with enforcement enabled and assignment name `Deny-Public-IP-NIC`. Confirm the actual assignment and compliance status in the portal before marking it implemented. No denied deployment test is evidenced. The policy restricts public-IP associations on NICs, not necessarily creation of standalone public IP resources.

## Budget

A budget was created at subscription scope because the resource-group scope was not available to the user. The requested configuration was a monthly 10-unit budget with actual-cost thresholds 50%, 80%, 100% and a 100% forecast threshold, where supported. Verify exact currency, settings and recipients in the portal. A budget sends alerts; it is not a hard cap. Keep the trial spending limit enabled.

## Shutdown and cleanup

Use the portal's Stop action and verify the VM status is **Stopped (deallocated)**. Disks and other retained resources can still incur charges. When the lab is no longer needed, review the resource group and delete it only after confirming that no unrelated resources are present. Directory test users and groups and subscription-level budgets are not deleted by resource group removal; review and clean them up separately. Never delete the subscription or directory itself as part of this lab.
