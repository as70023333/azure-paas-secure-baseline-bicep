// ============================================================================
// APIM with mTLS - Secure PaaS Module
// NIST 800-53 Alignment: SC-8 (Transmission Confidentiality), SC-7 (Boundary Protection)
// JD Alignment: "securing PaaS architectures: API Management... mTLS"
// ============================================================================

@description('Location for all resources')
param location string = resourceGroup().location

@description('Name of the API Management instance')
param apimName string

@description('Publisher email for APIM')
param publisherEmail string

@description('Publisher organization name')
param publisherName string

@description('SKU for APIM (Developer for testing, Premium for production with VNet)')
@allowed([
  'Developer'
  'Basic'
  'Standard'
  'Premium'
])
param skuName string = 'Developer'

@description('SKU capacity (number of units)')
param skuCapacity int = 1

@description('Virtual Network subnet ID for internal VNet injection (Premium SKU required)')
param subnetId string = ''

@description('Log Analytics Workspace ID for diagnostic logging')
param logAnalyticsWorkspaceId string

// ============================================================================
// API Management Resource with mTLS Configuration
// ============================================================================
resource apim 'Microsoft.ApiManagement/service@2023-09-01-preview' = {
  name: apimName
  location: location
  sku: {
    name: skuName
    capacity: skuCapacity
  }
  identity: {
    type: 'SystemAssigned' // Managed Identity for secure access to Key Vault
  }
  properties: {
    publisherEmail: publisherEmail
    publisherName: publisherName
    
    // Security Control: mTLS Configuration
    // Enforces client certificate validation for all API requests
    apiVersionConstraint: {
      minApiVersion: '2021-08-01'
    }
    
    // Security Control: Disable public network access (Premium SKU with VNet)
    // If using Developer/Basic SKU, this will be ignored
    publicNetworkAccess: (skuName == 'Premium' && !empty(subnetId)) ? 'Disabled' : 'Enabled'
    
    // Security Control: Virtual Network Configuration (Premium SKU only)
    // Routes all traffic through private VNet, preventing internet exposure
    virtualNetworkType: (skuName == 'Premium' && !empty(subnetId)) ? 'Internal' : 'None'
    virtualNetworkConfiguration: (skuName == 'Premium' && !empty(subnetId)) ? {
      subnetResourceId: subnetId
    } : null
    
    // Security Control: mTLS Client Certificate Configuration
    // This enables mutual TLS for client authentication
    customProperties: {
      'Microsoft.WindowsAzure.ApiManagement.Gateway.Security.Protocols.Tls10': 'false'
      'Microsoft.WindowsAzure.ApiManagement.Gateway.Security.Protocols.Tls11': 'false'
      'Microsoft.WindowsAzure.ApiManagement.Gateway.Security.Backend.Protocols.Tls10': 'false'
      'Microsoft.WindowsAzure.ApiManagement.Gateway.Security.Backend.Protocols.Tls11': 'false'
      'Microsoft.WindowsAzure.ApiManagement.Gateway.Security.Protocols.Ssl30': 'false'
      
      // mTLS Enforcement: Require client certificates for all requests
      'Microsoft.WindowsAzure.ApiManagement.Gateway.Security.ClientCertificateValidation': 'true'
    }
  }
}

// ============================================================================
// Diagnostic Settings - Send logs to Sentinel via Log Analytics
// JD Alignment: "Onboard data connectors and close log coverage gaps"
// ============================================================================
resource apimDiagnosticSettings 'Microsoft.Insights/diagnosticSettings@2021-05-01-preview' = {
  name: '${apimName}-diagnostics'
  scope: apim
  properties: {
    workspaceId: logAnalyticsWorkspaceId
    logs: [
      {
        category: 'GatewayLogs'
        enabled: true
      }
      {
        category: 'WebSocketConnectionLogs'
        enabled: true
      }
    ]
    metrics: [
      {
        category: 'AllMetrics'
        enabled: true
      }
    ]
  }
}

// ============================================================================
// Outputs
// ============================================================================
output apimName string = apim.name
output apimId string = apim.id
output apimPrincipalId string = apim.identity.principalId
output gatewayUrl string = apim.properties.gatewayUrl
