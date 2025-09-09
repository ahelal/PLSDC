// ============================================================================
// Private Endpoint Module
// ============================================================================
// Creates a Private Endpoint to connect to a Private Link Service
// ============================================================================

@description('Azure region for the Private Endpoint')
param location string = resourceGroup().location

@description('Name of the Private Endpoint')
param privateEndpointName string

@description('Subnet resource ID where Private Endpoint will be deployed')
param subnetId string

@description('Private Link Service resource ID to connect to')
param privateLinkServiceId string

@description('Request message for manual approval scenarios')
param requestMessage string = 'Please approve this Private Endpoint connection'

@description('Custom network interface name')
param customNetworkInterfaceName string = ''

@description('Tags to apply to the Private Endpoint')
param tags object = {}

// ============================================================================
// RESOURCES
// ============================================================================

resource privateEndpoint 'Microsoft.Network/privateEndpoints@2024-01-01' = {
  name: privateEndpointName
  location: location
  tags: tags
  properties: {
    subnet: {
      id: subnetId
    }
    customNetworkInterfaceName: !empty(customNetworkInterfaceName) ? customNetworkInterfaceName : null
    privateLinkServiceConnections: [
      {
        name: '${privateEndpointName}-connection'
        properties: {
          privateLinkServiceId: privateLinkServiceId
          requestMessage: requestMessage
        }
      }
    ]
  }
}

// ============================================================================
// OUTPUTS
// ============================================================================

@description('Private Endpoint resource ID')
output privateEndpointId string = privateEndpoint.id

@description('Private Endpoint name')
output privateEndpointName string = privateEndpoint.name

@description('Network interface resource ID')
output networkInterfaceId string = privateEndpoint.properties.networkInterfaces[0].id

@description('Private IP address of the Private Endpoint')
output privateIpAddress string = reference(privateEndpoint.properties.networkInterfaces[0].id, '2024-01-01').ipConfigurations[0].properties.privateIPAddress

@description('Provisioning state')
output provisioningState string = privateEndpoint.properties.provisioningState

@description('Connection state')
output connectionState string = privateEndpoint.properties.privateLinkServiceConnections[0].properties.privateLinkServiceConnectionState.status
