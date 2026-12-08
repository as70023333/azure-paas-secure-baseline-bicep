// ============================================================================
// Cosmos DB Secure Module - Zero Public Access, Private Endpoint Only
// NIST 800-53 Alignment: SC-7 (Boundary Protection), SC-28 (Protection of Information at Rest)
// JD Alignment: "securing PaaS architectures: Cosmos DB... private endpoints"
// ============================================================================

@description('Location for all resources')
param location string = resourceGroup().location

@description('Name of the Cosmos DB account')
param cosmosAccountName string

@description('Virtual Network subnet ID for private endpoint')
param subnetId string

@description('Log Analytics Workspace ID for diagnostic logging')
param logAnalyticsWorkspaceId string

@description('Default consistency level for Cosmos DB')
@allowed([
  'Eventual'
  'Session'
  'BoundedStaleness'
  'Strong'
  'ConsistentPrefix'
])
param defaultConsistencyLevel string = 'Session'

// ============================================================================
// Cosmos DB Account Resource
// ============================================================================
resource cosmosAccount 'Microsoft.DocumentDB/databaseAccounts@2023-04-15' = {
  name: cosmosAccountName
  location: location
  kind: 'GlobalDocumentDB'
  properties: {
    consistencyPolicy: {
      defaultConsistencyLevel: defaultConsistencyLevel
    }
    databaseAccountOfferType: 'Standard'
    
    // Security Control: Disable public network access (NIST SC-7)
    publicNetworkAccess: 'Disabled'
    
    // Security Control: Disable local authentication (force Entra ID / RBAC)
    disableLocalAuth: true
    
    // Security Control: Enable free tier (optional, good for cost optimization/FinOps)
    enableFreeTier: false
    
    // Security Control: Disable key-based metadata write access
    disableKeyBasedMetadataWriteAccess: true
    
    locations: [
      {
        locationName: location
        failoverPriority: 0
        isZoneRedundant: false
      }
    ]
  }
}

// ============================================================================
// Private Endpoint - Isolate Cosmos DB to VNet
// ============================================================================
resource privateEndpoint 'Microsoft.Network/privateEndpoints@2023-09-01' = {
  name: '${cosmosAccountName}-pe'
  location: location
  properties: {
    subnet: {
      id: subnetId
    }
    privateLinkServiceConnections: [
      {
        name: '${cosmosAccountName}-connection'
        properties: {
          privateLinkServiceId: cosmosAccount.id
          groupIds: [
            'sql'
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
        name: '${cosmosAccountName}-dns-config'
        properties: {
          privateDnsZoneId: resourceId('Microsoft.Network/privateDnsZones', 'privatelink.documents.azure.com')
        }
      }
    ]
  }
}

// ============================================================================
// Diagnostic Settings - Send audit logs to Sentinel
// JD Alignment: "Onboard data connectors and close log coverage gaps"
// ============================================================================
resource cosmosDiagnosticSettings 'Microsoft.Insights/diagnosticSettings@2021-05-01-preview' = {
  name: '${cosmosAccountName}-diagnostics'
  scope: cosmosAccount
  properties: {
    workspaceId: logAnalyticsWorkspaceId
    logs: [
      {
        category: 'DataPlaneRequests'
        enabled: true
      }
      {
        category: 'MongoRequests'
        enabled: true
      }
      {
        category: 'QueryRuntimeStatistics'
        enabled: true
      }
    ]
    metrics: [
      {
        category: 'Requests'
        enabled: true
      }
    ]
  }
}

// ============================================================================
// Outputs
// ============================================================================
output cosmosAccountName string = cosmosAccount.name
output cosmosAccountUri string = cosmosAccount.properties.documentEndpoint
