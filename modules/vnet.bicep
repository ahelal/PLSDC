// ============================================================================
// Virtual Network Module
// ============================================================================
// Creates a virtual network with configurable subnets
// ============================================================================

@description('Azure region for the virtual network')
param location string = resourceGroup().location

@description('Name of the virtual network')
param vnetName string

@description('Address prefix for the virtual network (e.g., 10.0.0.0/16)')
param addressPrefix string

@description('Array of subnet configurations')
param subnets array = []

@description('Enable DDoS protection')
param enableDdosProtection bool = false

@description('DDoS protection plan resource ID (required if enableDdosProtection is true)')
param ddosProtectionPlanId string = ''

@description('Tags to apply to the virtual network')
param tags object = {}

// ============================================================================
// RESOURCES
// ============================================================================

resource virtualNetwork 'Microsoft.Network/virtualNetworks@2024-01-01' = {
  name: vnetName
  location: location
  tags: tags
  properties: {
    addressSpace: {
      addressPrefixes: [
        addressPrefix
      ]
    }
    enableDdosProtection: enableDdosProtection
    ddosProtectionPlan: enableDdosProtection ? {
      id: ddosProtectionPlanId
    } : null
    subnets: [for subnet in subnets: {
      name: subnet.name
      properties: {
        addressPrefix: subnet.addressPrefix
        privateLinkServiceNetworkPolicies: subnet.?privateLinkServiceNetworkPolicies ?? 'Enabled'
        privateEndpointNetworkPolicies: subnet.?privateEndpointNetworkPolicies ?? 'Enabled'
        serviceEndpoints: subnet.?serviceEndpoints ?? []
        delegations: subnet.?delegations ?? []
      }
    }]
  }
}

// ============================================================================
// OUTPUTS
// ============================================================================

@description('Virtual Network resource ID')
output vnetId string = virtualNetwork.id

@description('Virtual Network name')
output vnetName string = virtualNetwork.name

@description('Virtual Network address prefix')
output vnetAddressPrefix string = addressPrefix

@description('Array of subnet resource IDs')
output subnetIds array = [for (subnet, i) in subnets: virtualNetwork.properties.subnets[i].id]

@description('Array of subnet names')
output subnetNames array = [for subnet in subnets: subnet.name]
