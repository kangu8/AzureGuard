#!/usr/bin/env bash
# Read-only Azure CLI inventory. Run az login and select the intended subscription first.
set -euo pipefail
rg="${1:-rg-azureguard}"
az resource list --resource-group "$rg" --query '[].{Name:name,Type:type,Location:location}' -o table
az vm list --resource-group "$rg" --show-details --query '[].{Name:name,Power:powerState}' -o table
az network nsg list --resource-group "$rg" --query '[].name' -o tsv | while IFS= read -r nsg; do
  printf '\nNSG: %s\n' "$nsg"
  az network nsg rule list --resource-group "$rg" --nsg-name "$nsg" --query '[].{Name:name,Priority:priority,Access:access,Direction:direction}' -o table
done
