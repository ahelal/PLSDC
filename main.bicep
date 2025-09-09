// ============================================================================
// Azure Private Link Service Direct Connect - Main Deployment Template
// ============================================================================
// This template deploys a complete PLS Direct Connect test environment
// including VNets, subnets, Private Link Service, and Private Endpoint
// ============================================================================

targetScope = 'resourceGroup'

// ============================================================================
// PARAMETERS
// ============================================================================

@description('Azure region for all resources')
param location string = resourceGroup().location

@description('Environment name (dev, test, prod)')
@allowed([
  'dev'
  'test'
  'prod'
])
param environmentName string = 'dev'

@description('Base name for all resources')
param baseName string = 'pls-directconnect'

@description('Address prefix for the provider virtual network')
param providerVnetAddressPrefix string = '10.0.0.0/16'

@description('Address prefix for the Private Link Service subnet')
param plsSubnetAddressPrefix string = '10.0.1.0/24'

@description('Destination IP address for direct routing (must be within VNet address space)')
param destinationIPAddress string = '10.0.1.100'

@description('Number of IP configurations for PLS (must be 2, 4, 6, or 8)')
@allowed([
  2
  4
  6
  8
])
param ipConfigCount int = 2

@description('Address prefix for the consumer virtual network')
param consumerVnetAddressPrefix string = '10.1.0.0/16'

@description('Address prefix for the Private Endpoint subnet')
param peSubnetAddressPrefix string = '10.1.1.0/24'

@description('Enable auto-approval for Private Endpoint connections')
param enableAutoApproval bool = true

@description('Subscription IDs allowed for auto-approval (empty array allows all)')
param autoApprovalSubscriptions array = []

@description('Subscription IDs with visibility to the Private Link Service')
param visibilitySubscriptions array = []

@description('Tags to apply to all resources')
param tags object = {
  Environment: environmentName
  Purpose: 'PLS Direct Connect Test'
  ManagedBy: 'Bicep'
  Feature: 'PrivateLinkService-DirectConnect'
}

// ============================================================================
// VARIABLES
// ============================================================================

var providerVnetName = '${baseName}-provider-vnet'
var consumerVnetName = '${baseName}-consumer-vnet'
var plsSubnetName = 'pls-subnet'
var peSubnetName = 'pe-subnet'
var plsName = '${baseName}-pls'
var privateEndpointName = '${baseName}-pe'

// ============================================================================
// PROVIDER VIRTUAL NETWORK
// ============================================================================

module providerVnet 'modules/vnet.bicep' = {
  name: 'deploy-provider-vnet'
  params: {
    location: location
    vnetName: providerVnetName
    addressPrefix: providerVnetAddressPrefix
    subnets: [
      {
        name: plsSubnetName
        addressPrefix: plsSubnetAddressPrefix
        // IMPORTANT: Must be disabled for PLS Direct Connect
        privateLinkServiceNetworkPolicies: 'Disabled'
        privateEndpointNetworkPolicies: 'Enabled'
      }
    ]
    tags: tags
  }
}

// ============================================================================
// PRIVATE LINK SERVICE DIRECT CONNECT
// ============================================================================

module privateLinkService 'modules/private-link-service.bicep' = {
  name: 'deploy-pls-directconnect'
  params: {
    location: location
    plsName: plsName
    subnetId: providerVnet.outputs.subnetIds[0]
    destinationIPAddress: destinationIPAddress
    ipConfigCount: ipConfigCount
    enableAutoApproval: enableAutoApproval
    autoApprovalSubscriptions: autoApprovalSubscriptions
    visibilitySubscriptions: visibilitySubscriptions
    tags: tags
  }
  dependsOn: [
    providerVnet
  ]
}

// ============================================================================
// CONSUMER VIRTUAL NETWORK
// ============================================================================

module consumerVnet 'modules/vnet.bicep' = {
  name: 'deploy-consumer-vnet'
  params: {
    location: location
    vnetName: consumerVnetName
    addressPrefix: consumerVnetAddressPrefix
    subnets: [
      {
        name: peSubnetName
        addressPrefix: peSubnetAddressPrefix
        privateLinkServiceNetworkPolicies: 'Enabled'
        // Must be disabled for Private Endpoints
        privateEndpointNetworkPolicies: 'Disabled'
      }
    ]
    tags: tags
  }
}

// ============================================================================
// PRIVATE ENDPOINT
// ============================================================================

module privateEndpoint 'modules/private-endpoint.bicep' = {
  name: 'deploy-private-endpoint'
  params: {
    location: location
    privateEndpointName: privateEndpointName
    subnetId: consumerVnet.outputs.subnetIds[0]
    privateLinkServiceId: privateLinkService.outputs.plsId
    tags: tags
  }
  dependsOn: [
    consumerVnet
    privateLinkService
  ]
}

// ============================================================================
// OUTPUTS
// ============================================================================

@description('Private Link Service resource ID')
output privateLinkServiceId string = privateLinkService.outputs.plsId

@description('Private Link Service name')
output privateLinkServiceName string = privateLinkService.outputs.plsName

@description('Private Link Service alias')
output privateLinkServiceAlias string = privateLinkService.outputs.plsAlias

@description('Destination IP address configured for direct routing')
output destinationIPAddress string = destinationIPAddress

@description('Number of IP configurations')
output ipConfigurationCount int = ipConfigCount

@description('Private Endpoint resource ID')
output privateEndpointId string = privateEndpoint.outputs.privateEndpointId

@description('Private Endpoint name')
output privateEndpointName string = privateEndpoint.outputs.privateEndpointName

@description('Private Endpoint private IP address')
output privateEndpointIpAddress string = privateEndpoint.outputs.privateIpAddress

@description('Provider Virtual Network ID')
output providerVnetId string = providerVnet.outputs.vnetId

@description('Consumer Virtual Network ID')
output consumerVnetId string = consumerVnet.outputs.vnetId

@description('Connection instructions')
output connectionInstructions string = 'Connect to ${privateEndpoint.outputs.privateIpAddress} to route traffic through PLS Direct Connect to ${destinationIPAddress}'
