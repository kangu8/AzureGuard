// AzureGuard - private Windows Server infrastructure lab.
// Refactored from the portal export; deploy to a new, empty resource group.
targetScope = 'resourceGroup'

@description('Azure region used by the lab.')
param location string = 'spaincentral'
param vnetName string = 'vnet-azureguard'
param managementNsgName string = 'nsg-management'
param serversNsgName string = 'nsg-servers'
param vmName string = 'vm-azureguard-srv01'
param nicName string = 'nic-azureguard-srv01'
param computerName string = 'azguard-srv01'
param vmSize string = 'Standard_D2s_v5'
param availabilityZone string = '1'
param osDiskSku string = 'StandardSSD_ZRS'
param adminUsername string = 'azureadmin'
@secure()
@description('Local Windows administrator password; supply securely at validation/deployment time.')
param adminPassword string

var tags = {
  Project: 'AzureGuard'
  Environment: 'Lab'
  ManagedBy: 'Bicep'
}
var managementPrefix = '10.10.1.0/24'
var serversPrefix = '10.10.2.0/24'

resource managementNsg 'Microsoft.Network/networkSecurityGroups@2024-05-01' = {
  name: managementNsgName
  location: location
  tags: tags
  properties: {
    securityRules: [
      {
        name: 'Deny-All-Inbound'
        properties: {
          description: 'Protect management subnet'
          priority: 100
          direction: 'Inbound'
          access: 'Deny'
          protocol: '*'
          sourcePortRange: '*'
          destinationPortRange: '*'
          sourceAddressPrefix: '*'
          destinationAddressPrefix: '*'
        }
      }
    ]
  }
}

resource serversNsg 'Microsoft.Network/networkSecurityGroups@2024-05-01' = {
  name: serversNsgName
  location: location
  tags: tags
  properties: {
    securityRules: [
      {
        name: 'Allow-RDP-Management'
        properties: {
          description: 'Allow RDP from management subnet'
          priority: 100
          direction: 'Inbound'
          access: 'Allow'
          protocol: 'TCP'
          sourcePortRange: '*'
          destinationPortRange: '3389'
          sourceAddressPrefix: managementPrefix
          destinationAddressPrefix: '*'
        }
      }
      {
        name: 'Deny-All-Inbound'
        properties: {
          description: 'Block unauthorized inbound traffic'
          priority: 200
          direction: 'Inbound'
          access: 'Deny'
          protocol: '*'
          sourcePortRange: '*'
          destinationPortRange: '*'
          sourceAddressPrefix: '*'
          destinationAddressPrefix: '*'
        }
      }
    ]
  }
}

resource vnet 'Microsoft.Network/virtualNetworks@2024-05-01' = {
  name: vnetName
  location: location
  tags: tags
  properties: {
    addressSpace: {
      addressPrefixes: [
        '10.10.0.0/16'
      ]
    }
    subnets: [
      // Present in the original export; unused by the lab workloads.
      {
        name: 'default'
        properties: {
          addressPrefix: '10.10.0.0/24'
          defaultOutboundAccess: false
        }
      }
      {
        name: 'snet-management'
        properties: {
          addressPrefix: managementPrefix
          defaultOutboundAccess: false
          networkSecurityGroup: {
            id: managementNsg.id
          }
        }
      }
      {
        name: 'snet-servers'
        properties: {
          addressPrefix: serversPrefix
          defaultOutboundAccess: false
          networkSecurityGroup: {
            id: serversNsg.id
          }
        }
      }
    ]
  }
}

resource nic 'Microsoft.Network/networkInterfaces@2024-05-01' = {
  name: nicName
  location: location
  tags: tags
  properties: {
    enableIPForwarding: false
    ipConfigurations: [
      {
        name: 'ipconfig1'
        properties: {
          privateIPAllocationMethod: 'Dynamic'
          privateIPAddressVersion: 'IPv4'
          primary: true
          subnet: {
            id: '${vnet.id}/subnets/snet-servers'
          }
          // No publicIPAddress association. The subnet NSG handles filtering.
        }
      }
    ]
  }
}

resource vm 'Microsoft.Compute/virtualMachines@2024-07-01' = {
  name: vmName
  location: location
  tags: union(tags, { Role: 'WindowsServer' })
  zones: [
    availabilityZone
  ]
  identity: {
    type: 'SystemAssigned'
  }
  properties: {
    hardwareProfile: {
      vmSize: vmSize
    }
    storageProfile: {
      imageReference: {
        publisher: 'microsoftwindowsserver'
        offer: 'windowsserver2022'
        sku: '2022-datacenter-g2'
        version: 'latest'
      }
      osDisk: {
        createOption: 'FromImage'
        caching: 'ReadWrite'
        managedDisk: {
          storageAccountType: osDiskSku
        }
        deleteOption: 'Delete'
      }
    }
    osProfile: {
      computerName: computerName
      adminUsername: adminUsername
      adminPassword: adminPassword
      windowsConfiguration: {
        provisionVMAgent: true
        enableAutomaticUpdates: true
      }
    }
    securityProfile: {
      securityType: 'TrustedLaunch'
      uefiSettings: {
        secureBootEnabled: true
        vTpmEnabled: true
      }
    }
    networkProfile: {
      networkInterfaces: [
        {
          id: nic.id
          properties: {
            deleteOption: 'Delete'
          }
        }
      ]
    }
    diagnosticsProfile: {
      bootDiagnostics: {
        enabled: true
      }
    }
  }
}

output virtualNetworkId string = vnet.id
output virtualMachineId string = vm.id
