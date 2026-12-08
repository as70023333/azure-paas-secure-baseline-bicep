// ============================================================================
// Key Vault Secure Module - Zero Public Access, CMK, RBAC
// NIST 800-53 Alignment: SC-28 (Protection of Information at Rest), AC-3 (Access Enforcement)
// JD Alignment: "Key Vault, managed identities, customer-managed keys"
// ============================================================================

@description('Location for all resources')
param location string = resourceGroup().location

@description('Name of the Key Vault')
param keyVaultName string

@description('Virtual Network subnet ID for private endpoint')
param subnetId string

@description('Log Analytics Workspace ID for diagnostic logging')
param logAnalyticsWorkspaceId string

@description('Tenant ID for the Key Vault')
param tenantId string = subscription().tenantId

@description('Object ID of the managed identity or user who will administer the Key Vault')
param adminObjectId string

// ============================================================================
// Key Vault Resource with Maximum Security Controls
// ============================================================================
resource keyVault 'Microsoft.KeyVault/vaults@2023-07-01' = {
  name: keyVaultName
  location: location
  properties: {
    tenantId: tenantId
    
    // Security Control: SKU Selection (Premium for HSM-backed keys)
    sku: {
      family: 'A'
      name: 'premium'
    }
    
    // Security Control: Enable Soft Delete (7-90 days recovery window)
    // Prevents accidental or malicious permanent deletion
    enableSoftDelete: true
    softDeleteRetentionInDays: 90
    
    // Security Control: Enable Purge Protection
    // Prevents permanent deletion even by administrators during soft-delete period
    enablePurgeProtection: true
    
    // Security Control: Disable Public Network Access
    // All access must go through private endpoint
    publicNetworkAccess: 'Disabled'
    
    // Security Control: Enable RBAC Authorization (not Access Policies)
    // Aligns with Entra ID least privilege model
    enableRbacAuthorization: true
    
    // Security Control: Network ACLs (redundant with private endpoint, but defense-in-depth)
    networkAcls: {
      defaultAction: 'Deny'
      bypass: 'AzureServices'
    }
  }
}

// ============================================================================
// Private Endpoint - Isolate Key Vault to VNet
// NIST 800-53 SC-7: Boundary Protection
// ============================================================================
resource privateEndpoint 'Microsoft.Network/privateEndpoints@2023-09-01' = {
  name: '${keyVaultName}-pe'
  location: location
  properties: {
    subnet: {
      id: subnetId
    }
    privateLinkServiceConnections: [
      {
        name: '${keyVaultName}-connection'
        properties: {
          privateLinkServiceId: keyVault.id
          groupIds: [
            'vault'
          ]
        }
      }
    ]
  }
}

// ============================================================================
// Private DNS Zone Group - Enable DNS resolution within VNet
// ============================================================================
resource privateDnsZoneGroup 'Microsoft.Network/privateEndpoints/privateDnsZoneGroups@2023-09-01' = {
  parent: privateEndpoint
  name: 'default'
  properties: {
    privateDnsZoneConfigs: [
      {
        name: '${keyVaultName}-dns-config'
        properties: {
          privateDnsZoneId: resourceId('Microsoft.Network/privateDnsZones', 'privatelink.vaultcore.azure.net')
        }
      }
    ]
  }
}

// ============================================================================
// Diagnostic Settings - Send audit logs to Sentinel
// JD Alignment: "Onboard data connectors and close log coverage gaps"
// ============================================================================
resource keyVaultDiagnosticSettings 'Microsoft.Insights/diagnosticSettings@2021-05-01-preview' = {
  name: '${keyVaultName}-diagnostics'
  scope: keyVault
  properties: {
    workspaceId: logAnalyticsWorkspaceId
    logs: [
      {
        category: 'AuditEvent'
        enabled: true
      }
      {
        category: 'AzurePolicyEvaluationDetails'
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
output keyVaultName string = keyVault.name
output keyVaultId string = keyVault.id
output keyVaultUri string = keyVault.properties.vaultUri
