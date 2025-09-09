// ============================================================================
// Private Link Service Direct Connect Module
// ============================================================================
// Creates an Azure Private Link Service configured for Direct Connect
// Routes traffic directly to a destination IP without load balancer
// ============================================================================

@description('Azure region for the Private Link Service')
param location string = resourceGroup().location

@description('Name of the Private Link Service')
param plsName string

@description('Subnet resource ID where PLS will be deployed')
param subnetId string

@description('Destination IP address for direct routing')
param destinationIPAddress string

@description('Number of IP configurations (must be 2, 4, 6, or 8 for HA)')
@allowed([
  2
  4
  6
  8
])
param ipConfigCount int = 2

@description('Enable proxy protocol (adds source IP info to packets)')
param enableProxyProtocol bool = false

@description('List of FQDNs for the service')
param fqdns array = []

@description('Enable auto-approval for private endpoint connections')
param enableAutoApproval bool = true

@description('Subscription IDs for auto-approval (empty for all)')
param autoApprovalSubscriptions array = []

@description('Subscription IDs with visibility to the PLS')
param visibilitySubscriptions array = []

@description('Tags to apply to the Private Link Service')
param tags object = {}

// ============================================================================
// RESOURCES
// ============================================================================

resource privateLinkService 'Microsoft.Network/privateLinkServices@2024-07-01' = {
  name: plsName
  location: location
  tags: tags
  properties: {
    // CRITICAL: Destination IP address for Direct Connect
    // This is the key feature that routes traffic to a specific IP
    destinationIPAddress: destinationIPAddress
    
    // Enable/disable proxy protocol
    enableProxyProtocol: enableProxyProtocol
    
    // Optional FQDNs
    fqdns: fqdns
    
    // IP configurations - MUST be at least 2 in multiples of 2 for HA
    ipConfigurations: [for i in range(0, ipConfigCount): {
      name: 'ipconfig${i + 1}'
      properties: {
        // First IP config must be primary
        primary: i == 0
        privateIPAllocationMethod: 'Dynamic'
        subnet: {
          id: subnetId
        }
      }
    }]
    
    // Auto-approval configuration
    autoApproval: enableAutoApproval ? {
      subscriptions: empty(autoApprovalSubscriptions) ? ['*'] : autoApprovalSubscriptions
    } : null
    
    // Visibility configuration
    visibility: {
      subscriptions: empty(visibilitySubscriptions) ? ['*'] : visibilitySubscriptions
    }
    
    // Note: loadBalancerFrontendIpConfigurations is NOT set
    // This is what makes it "Direct Connect" - no load balancer required
  }
}

// ============================================================================
// OUTPUTS
// ============================================================================

@description('Private Link Service resource ID')
output plsId string = privateLinkService.id

@description('Private Link Service name')
output plsName string = privateLinkService.name

@description('Private Link Service alias (use this to connect from other subscriptions)')
output plsAlias string = privateLinkService.properties.alias

@description('Destination IP address configured')
output destinationIP string = privateLinkService.properties.destinationIPAddress

@description('Number of IP configurations')
output ipConfigCount int = length(privateLinkService.properties.ipConfigurations)

@description('Private IP addresses of the IP configurations')
output ipConfigAddresses array = [for i in range(0, length(privateLinkService.properties.ipConfigurations)): privateLinkService.properties.ipConfigurations[i].properties.privateIPAddress]

@description('Provisioning state')
output provisioningState string = privateLinkService.properties.provisioningState
