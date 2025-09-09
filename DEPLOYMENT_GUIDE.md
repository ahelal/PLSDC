# Deployment Guide - Azure Private Link Service Direct Connect

## Prerequisites Checklist

Before deploying, ensure you have:

- [ ] Azure subscription with Owner or Contributor + User Access Administrator role
- [ ] Azure CLI (version 2.50.0+) or Azure PowerShell (version 10.0.0+)
- [ ] Feature flag `Microsoft.Network/AllowPrivateLinkserviceUDR` registered
- [ ] Deployment region is one of the supported regions
- [ ] Network architecture designed with destination IP address
- [ ] Bicep CLI (version 0.20.0+) installed

## Step-by-Step Deployment

### Step 1: Register Feature Flag

This is a **critical prerequisite** that must be completed before deployment.

```bash
# Azure CLI
az feature register \
  --namespace Microsoft.Network \
  --name AllowPrivateLinkserviceUDR

# Check registration status (wait until "Registered")
az feature show \
  --namespace Microsoft.Network \
  --name AllowPrivateLinkserviceUDR \
  --query properties.state

# Re-register provider after feature is registered
az provider register --namespace Microsoft.Network
```

**PowerShell:**
```powershell
Register-AzProviderFeature `
  -FeatureName AllowPrivateLinkserviceUDR `
  -ProviderNamespace Microsoft.Network

# Check status
Get-AzProviderFeature `
  -FeatureName AllowPrivateLinkserviceUDR `
  -ProviderNamespace Microsoft.Network

# Re-register provider
Register-AzResourceProvider -ProviderNamespace Microsoft.Network
```

⏱️ **Note**: Feature registration can take 15-30 minutes.

### Step 2: Validate Bicep Templates

```bash
# Validate main template syntax
az bicep build --file main.bicep

# Validate deployment (dry run)
az deployment group validate \
  --resource-group rg-pls-directconnect \
  --template-file main.bicep \
  --parameters parameters/dev.bicepparam

# Run validation tests
az deployment group validate \
  --resource-group rg-pls-directconnect \
  --template-file test/deployment-validation.bicep \
  --parameters location=westus testDestinationIP='10.0.1.100'
```

### Step 3: Create Resource Group

```bash
# Azure CLI
az group create \
  --name rg-pls-directconnect \
  --location westus \
  --tags Environment=dev Purpose=Testing

# PowerShell
New-AzResourceGroup `
  -Name rg-pls-directconnect `
  -Location westus `
  -Tag @{Environment="dev"; Purpose="Testing"}
```

### Step 4: Deploy Infrastructure

#### Option A: Using Parameter File (Recommended)

```bash
# Development deployment
az deployment group create \
  --resource-group rg-pls-directconnect \
  --template-file main.bicep \
  --parameters parameters/dev.bicepparam \
  --name pls-dc-deployment-$(date +%Y%m%d-%H%M%S)

# Production deployment
az deployment group create \
  --resource-group rg-pls-directconnect-prod \
  --template-file main.bicep \
  --parameters parameters/prod.bicepparam \
  --name pls-dc-prod-deployment-$(date +%Y%m%d-%H%M%S) \
  --confirm-with-what-if
```

#### Option B: Using Inline Parameters

```bash
az deployment group create \
  --resource-group rg-pls-directconnect \
  --template-file main.bicep \
  --parameters \
    environmentName=dev \
    location=westus \
    baseName=pls-dc-test \
    destinationIPAddress=10.0.1.100 \
    ipConfigCount=2 \
    providerVnetAddressPrefix=10.0.0.0/16 \
    consumerVnetAddressPrefix=10.1.0.0/16
```

#### PowerShell Deployment

```powershell
New-AzResourceGroupDeployment `
  -ResourceGroupName rg-pls-directconnect `
  -TemplateFile main.bicep `
  -TemplateParameterFile parameters/dev.bicepparam `
  -Name "pls-dc-deployment-$(Get-Date -Format 'yyyyMMdd-HHmmss')" `
  -Verbose
```

### Step 5: Monitor Deployment

```bash
# Watch deployment progress
az deployment group show \
  --resource-group rg-pls-directconnect \
  --name pls-dc-deployment-20241109-120000 \
  --query properties.provisioningState

# Get deployment outputs
az deployment group show \
  --resource-group rg-pls-directconnect \
  --name pls-dc-deployment-20241109-120000 \
  --query properties.outputs
```

### Step 6: Verify Deployment

```bash
# Check Private Link Service
az network private-link-service show \
  --resource-group rg-pls-directconnect \
  --name pls-dc-dev-pls

# List Private Endpoint connections
az network private-link-service list \
  --resource-group rg-pls-directconnect

# Check Private Endpoint
az network private-endpoint show \
  --resource-group rg-pls-directconnect \
  --name pls-dc-dev-pe
```

### Step 7: Test Connectivity

#### From Consumer VM

```bash
# Get Private Endpoint IP
PE_IP=$(az network private-endpoint show \
  --resource-group rg-pls-directconnect \
  --name pls-dc-dev-pe \
  --query 'customDnsConfigs[0].ipAddresses[0]' -o tsv)

# Test connectivity (requires a test VM in consumer VNet)
# SSH into consumer VM, then:
ping $PE_IP
nc -zv $PE_IP 80
curl http://$PE_IP
```

## Post-Deployment Configuration

### Configure Destination Resource

Ensure your destination IP (10.0.1.100) is configured on a resource in the provider VNet:
- VM with static IP
- Load balancer frontend IP
- Virtual appliance
- Database endpoint

### Enable Monitoring

```bash
# Enable diagnostic logs for PLS
az monitor diagnostic-settings create \
  --name pls-diagnostics \
  --resource $(az network private-link-service show \
    --resource-group rg-pls-directconnect \
    --name pls-dc-dev-pls --query id -o tsv) \
  --logs '[{"category": "AllLogs", "enabled": true}]' \
  --metrics '[{"category": "AllMetrics", "enabled": true}]' \
  --workspace $(az monitor log-analytics workspace show \
    --resource-group rg-monitoring \
    --workspace-name law-monitoring --query id -o tsv)
```

### Configure Network Security Groups

```bash
# Create NSG for PLS subnet
az network nsg create \
  --resource-group rg-pls-directconnect \
  --name nsg-pls-subnet

# Add rule to allow traffic from Private Endpoint
az network nsg rule create \
  --resource-group rg-pls-directconnect \
  --nsg-name nsg-pls-subnet \
  --name Allow-PE-Traffic \
  --priority 100 \
  --source-address-prefixes 10.1.0.0/16 \
  --destination-address-prefixes 10.0.1.100/32 \
  --destination-port-ranges '*' \
  --access Allow \
  --protocol '*'

# Associate NSG with subnet
az network vnet subnet update \
  --resource-group rg-pls-directconnect \
  --vnet-name pls-dc-dev-provider-vnet \
  --name pls-subnet \
  --network-security-group nsg-pls-subnet
```

## Troubleshooting

### Issue: Feature flag not registered

```bash
# Check status
az feature show \
  --namespace Microsoft.Network \
  --name AllowPrivateLinkserviceUDR

# If state is "Registering", wait and try again
# If state is "NotRegistered", re-run registration
```

### Issue: Deployment fails with "minimum 2 IP configurations"

Edit your parameter file and ensure `ipConfigCount` is set to 2, 4, 6, or 8.

### Issue: Cannot reach destination IP

1. Verify destination IP is in the VNet range:
   ```bash
   az network vnet show \
     --resource-group rg-pls-directconnect \
     --name pls-dc-dev-provider-vnet \
     --query addressSpace
   ```

2. Check NSG rules allow traffic
3. Verify IP forwarding is enabled if required

### Issue: Private Endpoint connection pending

```bash
# Approve the connection manually
az network private-endpoint-connection approve \
  --resource-group rg-pls-directconnect \
  --resource-name pls-dc-dev-pls \
  --name <connection-name> \
  --type Microsoft.Network/privateLinkServices \
  --description "Approved for testing"
```

## Cleanup

### Remove all resources

```bash
# Azure CLI
az group delete \
  --name rg-pls-directconnect \
  --yes \
  --no-wait

# PowerShell
Remove-AzResourceGroup `
  -Name rg-pls-directconnect `
  -Force `
  -AsJob
```

### Unregister feature flag (optional)

```bash
# Note: This affects the entire subscription
az feature unregister \
  --namespace Microsoft.Network \
  --name AllowPrivateLinkserviceUDR
```

## Next Steps

1. **Configure monitoring alerts**: Set up Azure Monitor alerts for connectivity issues
2. **Implement backup strategy**: Document the configuration for disaster recovery
3. **Security hardening**: Review and apply security best practices
4. **Performance testing**: Test bandwidth and latency requirements
5. **Documentation**: Update internal documentation with deployment details

## Support

For issues:
1. Check the [troubleshooting guide](./README.md#troubleshooting)
2. Review [Azure Private Link documentation](https://learn.microsoft.com/azure/private-link/)
3. Contact Azure Support if needed

---

**Last Updated**: November 2025
