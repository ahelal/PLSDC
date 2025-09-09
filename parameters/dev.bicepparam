// ============================================================================
// Development Environment Parameters
// ============================================================================
// Parameter file for development environment deployment
// ============================================================================

using '../main.bicep'

// Environment configuration
param environmentName = 'dev'
param location = 'westus'
param baseName = 'pls-dc-dev'

// Provider network configuration
param providerVnetAddressPrefix = '10.0.0.0/16'
param plsSubnetAddressPrefix = '10.0.1.0/24'

// CRITICAL: Destination IP must be within the VNet and statically routable
param destinationIPAddress = '10.0.1.100'

// IP Configuration - minimum 2 for HA, must be in multiples of 2
param ipConfigCount = 2

// Consumer network configuration
param consumerVnetAddressPrefix = '10.1.0.0/16'
param peSubnetAddressPrefix = '10.1.1.0/24'

// Auto-approval settings for dev environment
param enableAutoApproval = true
param autoApprovalSubscriptions = [] // Empty array allows all subscriptions
param visibilitySubscriptions = [] // Empty array allows all subscriptions

// Tags for dev environment
param tags = {
  Environment: 'Development'
  Purpose: 'PLS Direct Connect Testing'
  ManagedBy: 'Bicep'
  Feature: 'PrivateLinkService-DirectConnect'
  CostCenter: 'Engineering'
  Owner: 'DevOps Team'
}
