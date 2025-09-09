# Azure Private Link Service Direct Connect - Test Implementation

## Overview

This repository contains Bicep Infrastructure as Code (IaC) templates for testing **Azure Private Link Service (PLS) Direct Connect**, a preview feature that allows you to route traffic directly to a specific, privately routable destination IP address within your virtual network, bypassing traditional load balancer requirements.

## What is Private Link Service Direct Connect?

Private Link Service Direct Connect expands on traditional Azure Private Link capabilities by enabling direct IP-based connectivity scenarios. Instead of requiring a load balancer backend, PLS Direct Connect routes traffic directly to a destination IP address within your virtual network.

### Key Capabilities

- **Direct IP Routing**: Route traffic to a specific destination IP address without load balancer overhead
- **Precise Traffic Control**: Custom routing scenarios with full control over traffic destination
- **Extended Scenarios**: 
  - Secure access to on-premises resources
  - Third-party SaaS integration
  - Virtual appliance connectivity
  - Database connections requiring static IPs
  - Legacy application support

### Common Use Cases

1. **Database Connectivity**: Applications requiring static IP connections to databases
2. **Custom Applications**: Scenarios that don't work with load balancer forwarding
3. **Legacy Systems**: Applications requiring direct IP-based routing
4. **User-Defined Routing (UDR)**: Scenarios requiring UDR with Private Link
5. **Hybrid Connectivity**: On-premises resource access

## Architecture

```
┌─────────────────────────────────────────────────────────────┐
│                    Consumer Subscription                     │
│  ┌────────────────────────────────────────────────────────┐ │
│  │  Virtual Network (10.1.0.0/16)                         │ │
│  │  ┌──────────────────────────────────────────────┐     │ │
│  │  │  Private Endpoint (10.1.1.4)                 │     │ │
│  │  │  - Connects to PLS                           │     │ │
│  │  │  - Privately routable within VNet            │     │ │
│  │  └──────────────────────────────────────────────┘     │ │
│  └────────────────────────────────────────────────────────┘ │
└─────────────────────────────────────────────────────────────┘
                            │
                            │ Private Connection
                            ▼
┌─────────────────────────────────────────────────────────────┐
│                    Provider Subscription                     │
│  ┌────────────────────────────────────────────────────────┐ │
│  │  Virtual Network (10.0.0.0/16)                         │ │
│  │  ┌──────────────────────────────────────────────┐     │ │
│  │  │  Private Link Service Direct Connect         │     │ │
│  │  │  - IP Config 1: 10.0.1.5 (Primary)           │     │ │
│  │  │  - IP Config 2: 10.0.1.6 (Secondary)         │     │ │
│  │  │  - Destination IP: 10.0.1.100                │     │ │
│  │  └──────────────────────────────────────────────┘     │ │
│  │                        │                               │ │
│  │                        ▼                               │ │
│  │  ┌──────────────────────────────────────────────┐     │ │
│  │  │  Target Resource (10.0.1.100)                │     │ │
│  │  │  - Database / Application / Virtual Appliance│     │ │
│  │  └──────────────────────────────────────────────┘     │ │
│  └────────────────────────────────────────────────────────┘ │
└─────────────────────────────────────────────────────────────┘
```

## Key Requirements

### Minimum Configuration

- **At least 2 IP configurations**: Required for high availability (must be in multiples of 2, maximum 8)
- **Static destination IP address**: Must be reachable within your virtual network
- **Disable privateLinkServiceNetworkPolicies**: Property should be set to `Disabled` on the subnet

### Feature Flag

Before deploying, you must enable the preview feature flag:

```bash
# Azure CLI
az feature register --namespace Microsoft.Network --name AllowPrivateLinkserviceUDR
az feature show --namespace Microsoft.Network --name AllowPrivateLinkserviceUDR
az provider register -n Microsoft.Network

# PowerShell
Register-AzProviderFeature -FeatureName AllowPrivateLinkserviceUDR -ProviderNamespace Microsoft.Network
Get-AzProviderFeature -FeatureName AllowPrivateLinkserviceUDR -ProviderNamespace Microsoft.Network
Register-AzResourceProvider -ProviderNamespace Microsoft.Network
```

## Limitations

⚠️ **Important Limitations to Consider:**

1. **IP Configuration Minimum**: At least 2 IP configurations required (multiples of 2, max 8)
2. **Subscription Limit**: Maximum of 10 PLS Direct Connect per region per subscription (hardware limitation)
3. **Bandwidth**: Each PLS Direct Connect supports up to 10 Gbps bandwidth
4. **Static IP Only**: Target destination IP must be statically allocated
5. **Regional Restrictions**: Source private endpoint, PLS, and client VM must be in the same region (preview limitation)
6. **Regional Availability**: Available in limited regions during preview:
   - North Central US
   - East US 2
   - Central US
   - South Central US
   - West US, West US 2, West US 3
   - Southeast Asia
   - Australia East
   - Spain Central

## Project Structure

```
.
├── README.md                           # This file
├── main.bicep                          # Main deployment template
├── modules/
│   ├── vnet.bicep                     # Virtual network module
│   ├── private-link-service.bicep     # PLS Direct Connect module
│   └── private-endpoint.bicep         # Private endpoint module
├── parameters/
│   ├── dev.bicepparam                 # Development parameters
│   └── prod.bicepparam                # Production parameters
└── test/
    └── deployment-validation.bicep     # Deployment validation tests
```

## Deployment Instructions

### Prerequisites

1. Azure subscription with appropriate permissions
2. Azure CLI or PowerShell installed
3. Feature flag `AllowPrivateLinkserviceUDR` registered
4. Virtual network with routable IP address space

### Step 1: Enable Feature Flag

```bash
# Register the feature
az feature register --namespace Microsoft.Network --name AllowPrivateLinkserviceUDR

# Wait for registration (may take a few minutes)
az feature show --namespace Microsoft.Network --name AllowPrivateLinkserviceUDR

# Re-register the provider
az provider register -n Microsoft.Network
```

### Step 2: Deploy Infrastructure

#### Using Azure CLI

```bash
# Create resource group
az group create --name rg-pls-directconnect --location westus

# Deploy the Bicep template
az deployment group create \
  --resource-group rg-pls-directconnect \
  --template-file main.bicep \
  --parameters parameters/dev.bicepparam
```

#### Using PowerShell

```powershell
# Create resource group
New-AzResourceGroup -Name rg-pls-directconnect -Location westus

# Deploy the Bicep template
New-AzResourceGroupDeployment `
  -ResourceGroupName rg-pls-directconnect `
  -TemplateFile main.bicep `
  -TemplateParameterFile parameters/dev.bicepparam
```

### Step 3: Verify Deployment

```bash
# Check Private Link Service
az network private-link-service show \
  --name pls-directconnect \
  --resource-group rg-pls-directconnect

# Check Private Endpoint connections
az network private-link-service list-pe-connection \
  --name pls-directconnect \
  --resource-group rg-pls-directconnect
```

## Configuration Parameters

| Parameter | Description | Default | Required |
|-----------|-------------|---------|----------|
| `location` | Azure region for deployment | `westus` | Yes |
| `environmentName` | Environment name (dev/test/prod) | `dev` | Yes |
| `vnetAddressPrefix` | Virtual network address space | `10.0.0.0/16` | Yes |
| `subnetAddressPrefix` | Subnet address space for PLS | `10.0.1.0/24` | Yes |
| `destinationIPAddress` | Target IP for direct routing | `10.0.1.100` | Yes |
| `ipConfigCount` | Number of IP configs (2, 4, 6, or 8) | `2` | Yes |

## Testing Connectivity

After deployment, test the connectivity:

```bash
# From a VM in the consumer VNet
# Test connection to the Private Endpoint IP
nc -zv <private-endpoint-ip> <port>

# Or use curl for HTTP services
curl http://<private-endpoint-ip>:<port>

# Check DNS resolution if using Private DNS
nslookup <private-endpoint-fqdn>
```

## Monitoring and Troubleshooting

### Common Issues

#### Issue: "You must include a minimum of 2 IP configurations in multiples of 2"

**Solution**: Ensure your deployment specifies at least 2 IP configurations. Update the `ipConfigCount` parameter.

#### Issue: "Cannot reach destination IP address"

**Solution**: Verify:
- Destination IP is reachable within the virtual network
- No IP forwarding or NAT between PLS and destination IP
- Network security groups allow required traffic
- IP forwarding is enabled if required by subscription policy

#### Issue: "Feature flag not registered"

**Solution**: Check feature registration status:
```bash
az feature show --namespace Microsoft.Network --name AllowPrivateLinkserviceUDR
```

### Monitoring Metrics

Monitor these key metrics in Azure Monitor:

- **ByteCount**: Total bytes transferred through the PLS
- **PacketCount**: Total packets processed
- **SynCount**: Number of SYN packets
- **ConnectionCount**: Active connections

## Best Practices

1. **High Availability**: Always use minimum 2 IP configurations (multiples of 2)
2. **Network Policies**: Disable `privateLinkServiceNetworkPolicies` on the subnet
3. **Security**: Use Network Security Groups to control traffic
4. **Monitoring**: Enable diagnostic logs for troubleshooting
5. **Documentation**: Maintain clear documentation of destination IP mappings
6. **Testing**: Test connectivity thoroughly before production use
7. **Regional Deployment**: Ensure all resources are in the same supported region

## Security Considerations

- Use Private Endpoints to avoid public internet exposure
- Implement NSG rules to restrict traffic to authorized sources
- Enable Azure Private Link service connection approval
- Use Azure Policy to enforce security standards
- Monitor access logs regularly
- Implement least-privilege RBAC roles

## Cost Optimization

- **PLS Charges**: Charged per hour of deployment
- **Data Transfer**: Inbound data is free, outbound data is charged
- **IP Addresses**: Private IP addresses have no additional cost
- **Bandwidth**: Up to 10 Gbps per PLS (consider multiple PLS for higher bandwidth)

## Cleanup

To remove all resources:

```bash
# Azure CLI
az group delete --name rg-pls-directconnect --yes --no-wait

# PowerShell
Remove-AzResourceGroup -Name rg-pls-directconnect -Force
```

## Portal Access

For portal-based configuration during preview:

👉 Access the preview portal feature at: https://aka.ms/PortalPLSDirectConnect

## Additional Resources

- [Official Documentation](https://learn.microsoft.com/en-us/azure/private-link/configure-private-link-service-direct-connect)
- [Azure Private Link Overview](https://learn.microsoft.com/en-us/azure/private-link/private-link-overview)
- [Private Link Service Overview](https://learn.microsoft.com/en-us/azure/private-link/private-link-service-overview)
- [Troubleshooting Guide](https://learn.microsoft.com/en-us/azure/private-link/troubleshoot-private-link-connectivity)

## FAQs

**Q: Can I migrate existing Private Link Services to Direct Connect?**  
A: No, migration is not supported. You must deploy a new Private Link Service.

**Q: Which Azure clients support this feature?**  
A: PowerShell, Azure CLI, Terraform, and Bicep. Portal support is available via preview link.

**Q: Does this work across regions?**  
A: No, during preview all resources must be in the same region (limitation will be removed at GA).

**Q: What happens if I have an IP forwarding policy?**  
A: Subscription policies that disable IP forwarding must be disabled for proper configuration.

## Contributing

This is a test implementation. For production use:
1. Review and adjust security settings
2. Implement proper monitoring and alerting
3. Add backup and disaster recovery considerations
4. Follow your organization's governance policies

## License

This is a sample implementation for testing purposes.

## Support

This feature is in **public preview**. For issues:
- Check the [troubleshooting guide](https://learn.microsoft.com/en-us/azure/private-link/troubleshoot-private-link-connectivity)
- Review [Azure support options](https://azure.microsoft.com/support/options/)
- Open an issue in this repository for template-specific questions

---

**Last Updated**: November 2025  
**Preview Status**: Public Preview  
**API Version**: 2024-07-01
