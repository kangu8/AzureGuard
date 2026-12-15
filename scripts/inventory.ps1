# Read-only Azure resource inventory. Requires the Az PowerShell module and an authorized session.
param([string]$ResourceGroup = 'rg-azureguard')
$ErrorActionPreference = 'Stop'
if (-not (Get-AzContext)) { throw 'Sign in using Connect-AzAccount first.' }
Get-AzResource -ResourceGroupName $ResourceGroup | Select-Object Name, ResourceType, Location | Format-Table
Get-AzVM -ResourceGroupName $ResourceGroup -Status | Select-Object Name, PowerState | Format-Table
Get-AzNetworkSecurityGroup -ResourceGroupName $ResourceGroup | ForEach-Object {
    Write-Output "NSG: $($_.Name)"
    $_.SecurityRules | Select-Object Name, Priority, Direction, Access, Protocol | Format-Table
}
