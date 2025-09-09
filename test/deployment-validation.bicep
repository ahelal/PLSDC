// ============================================================================
// Deployment Validation Test
// ============================================================================
// This file validates that the deployment meets all requirements
// Run: az deployment group validate --template-file deployment-validation.bicep
// ============================================================================

targetScope = 'resourceGroup'

@description('Location for validation')
param location string = resourceGroup().location

@description('Test destination IP')
param testDestinationIP string = '10.0.1.100'

@description('Test IP config count')
@allowed([2, 4, 6, 8])
param testIpConfigCount int = 2

// ============================================================================
// VALIDATION TESTS
// ============================================================================

// Test 1: Validate minimum IP configuration count
var isValidIpCount = testIpConfigCount >= 2 && testIpConfigCount <= 8 && testIpConfigCount % 2 == 0
var ipCountValidation = isValidIpCount ? 'PASS' : 'FAIL'

// Test 2: Validate destination IP format
var ipParts = split(testDestinationIP, '.')
var isValidIpFormat = length(ipParts) == 4
var ipFormatValidation = isValidIpFormat ? 'PASS' : 'FAIL'

// Test 3: Validate location is in supported regions
var supportedRegions = [
  'northcentralus'
  'eastus2'
  'centralus'
  'southcentralus'
  'westus'
  'westus2'
  'westus3'
  'southeastasia'
  'australiaeast'
  'spaincentral'
]
var isValidLocation = contains(supportedRegions, toLower(location))
var locationValidation = isValidLocation ? 'PASS' : 'FAIL'

// ============================================================================
// OUTPUTS
// ============================================================================

output validationResults object = {
  ipConfigurationCount: {
    test: 'IP Configuration Count (must be 2, 4, 6, or 8)'
    value: testIpConfigCount
    status: ipCountValidation
    message: isValidIpCount ? 'Valid IP configuration count' : 'Invalid IP configuration count. Must be 2, 4, 6, or 8'
  }
  destinationIpFormat: {
    test: 'Destination IP Format'
    value: testDestinationIP
    status: ipFormatValidation
    message: isValidIpFormat ? 'Valid IP address format' : 'Invalid IP address format'
  }
  regionSupport: {
    test: 'Region Support (preview limitation)'
    value: location
    status: locationValidation
    message: isValidLocation ? 'Region is supported' : 'WARNING: Region may not be supported in preview. Supported: ${join(supportedRegions, ', ')}'
  }
  overallStatus: {
    test: 'Overall Validation'
    status: (ipCountValidation == 'PASS' && ipFormatValidation == 'PASS') ? 'PASS' : 'FAIL'
    message: (ipCountValidation == 'PASS' && ipFormatValidation == 'PASS') ? 'All critical validations passed' : 'One or more validations failed'
  }
}

output requirements object = {
  minimumIpConfigs: 2
  maximumIpConfigs: 8
  ipConfigMultiple: 2
  maxPlsPerSubscription: 10
  maxBandwidthGbps: 10
  supportedApiVersion: '2024-07-01'
  featureFlag: 'Microsoft.Network/AllowPrivateLinkserviceUDR'
  privateLinkServiceNetworkPolicies: 'Disabled'
  supportedRegions: supportedRegions
}
