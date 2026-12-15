# Identity and access management

## Lab accounts

| Account alias | Group | Azure RBAC role at resource group scope |
| --- | --- | --- |
| admin-lab | SG-IT-Admins | Contributor |
| soporte-lab | SG-IT-Support | Reader |
| empleado-lab | SG-Employees | None |

Create member accounts with temporary passwords in Entra ID, and use assigned security groups. Assign the roles under `rg-azureguard > Access control (IAM)`. Do not grant the accounts global administrator or subscription-wide roles. Contributor can manage resources but cannot grant Azure RBAC roles; Reader can inspect resources but cannot modify them. These assumptions depend on the absence of other grants or inherited permissions.

## Authentication

The test accounts were used to sign in to Azure. MFA was configured when prompted. Keep authentication protections enabled and never publish QR codes or recovery information.

## Employee offboarding

The lab includes a reported offboarding exercise: disable the employee account, revoke sessions and remove group access, then verify the access restriction. Session revocation does not guarantee immediate invalidation of every existing access token. Review sign-in and audit logs, redact account identifiers and IP addresses, and document the observed outcome.

## Audit

Entra sign-in logs are used to review sign-in outcomes and authentication details; audit logs are used for directory changes. Azure Activity Log records Azure resource management operations, not all directory events.
