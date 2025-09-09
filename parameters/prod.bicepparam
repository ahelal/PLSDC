// ============================================================================
// Production Environment Parameters
// ============================================================================
// Parameter file for production environment deployment
// Use with caution - ensure all settings are reviewed
// ============================================================================

using '../main.bicep'

// Environment configuration
param environmentName = 'prod'
param location = 'westus'
param baseName = 'pls-dc-prod'

// Provider network configuration
param providerVnetAddressPrefix = '10.10.0.0/16'
param plsSubnetAddressPrefix = '10.10.1.0/24'

// CRITICAL: Destination IP must be within the VNet and statically routable
// Ensure this IP is properly configured and monitored
param destinationIPAddress = '10.10.1.100'

// IP Configuration - use 4 for better HA in production
param ipConfigCount = 4

// Consumer network configuration
param consumerVnetAddressPrefix = '10.11.0.0/16'
param peSubnetAddressPrefix = '10.11.1.0/24'

// Auto-approval settings for production - more restrictive
param enableAutoApproval = true
// TODO: Replace with actual subscription IDs for production
param autoApprovalSubscriptions = [
  // 'xxxxxxxx-xxxx-xxxx-xxxx-xxxxxxxxxxxx'  // Prod Subscription 1
  // 'yyyyyyyy-yyyy-yyyy-yyyy-yyyyyyyyyyyy'  // Prod Subscription 2
]
param visibilitySubscriptions = [
  // 'xxxxxxxx-xxxx-xxxx-xxxx-xxxxxxxxxxxx'  // Prod Subscription 1
  // 'yyyyyyyy-yyyy-yyyy-yyyy-yyyyyyyyyyyy'  // Prod Subscription 2
]

// Tags for production environment
param tags = {
  Environment: 'Production'
  Purpose: 'PLS Direct Connect'
  ManagedBy: 'Bicep'
  Feature: 'PrivateLinkService-DirectConnect'
  CostCenter: 'Production-Networking'
  Owner: 'Network Operations'
  Criticality: 'High'
  BackupPolicy: 'Daily'
  MonitoringEnabled: 'True'
}
