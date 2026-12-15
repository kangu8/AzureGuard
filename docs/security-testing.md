# Network and authorization tests

## Custom NSG rules

| NSG | Priority | Direction | Source | Destination | Protocol / port | Action |
| --- | ---: | --- | --- | --- | --- | --- |
| nsg-management | 100 | Inbound | Any | Any | Any | Deny |
| nsg-servers | 100 | Inbound | 10.10.1.0/24 | Any | TCP 3389 | Allow |
| nsg-servers | 200 | Inbound | Any | Any | Any | Deny |

Default outbound NSG rules remain unchanged. NSGs are stateful, and lower priority numbers are evaluated first. The explicit deny supersedes default inbound VNet allow rules. Private subnets without explicit outbound connectivity do not acquire internet access merely because an NSG allows it.

## Network Watcher: IP flow verify

Use the running VM and its NIC, direction Inbound, protocol TCP, local IP `10.10.2.4` (check current VM IP), remote port `60000`.

| Remote IP | Local port | Expected rule | Reported result |
| --- | ---: | --- | --- |
| 10.10.1.10 | 3389 | Allow-RDP-Management | Allow |
| 203.0.113.10 | 3389 | Deny-All-Inbound | Deny |
| 10.10.1.10 | 445 | Deny-All-Inbound | Deny |

The external address is documentation-only. The management address is simulated; no client VM exists there. This is a rule evaluation, not a live connectivity test. During the lab, unexpected results led to checking local/remote ports and the actual rule action rather than relying on its name; corrected tests were reported as completed.

## RBAC tests

Sign in separately with each test account. Reader: inspect resources, attempt a harmless tag change (denied). Contributor: save a test tag (allowed). Employee: confirm no lab resources are accessible. The Reader denial was reported but its screenshot was not retained for the repository. No permission-granting operation was attempted. Remove test tags when done if desired.
