// ============================================================================
// Main Deployment - Orchestrates Secure PaaS Baseline
// ============================================================================

targetScope = 'resourceGroup'

@description('Location for all resources')
param location string = resourceGroup().location

@description('Log Analytics Workspace ID for diagnostic logging')
param logAnalyticsWorkspaceId string

@description('Virtual Network subnet ID for private endpoints')
param subnetId string

@description('Object ID of the administrator (managed identity or user)')
param adminObjectId string

// ============================================================================
// Deploy API Management with mTLS
// ============================================================================
module apimModule 'modules/apim-mtls.bicep' = {
  name: 'apim-deployment'
  params: {
    location: location
    apimName: 'apim-${uniqueString(resourceGroup().id)}'
    publisherEmail: 'security@example.com'
    publisherName: 'DSHS IE&E Platform Team'
    skuName: 'Developer' // Change to 'Premium' for production with VNet
    subnetId: subnetId
    logAnalyticsWorkspaceId: logAnalyticsWorkspaceId
  }
}

// ============================================================================
// Deploy Key Vault with Maximum Security
// ============================================================================
module keyVaultModule 'modules/keyvault-secure.bicep' = {
  name: 'keyvault-deployment'
  params: {
    location: location
    keyVaultName: 'kv-${uniqueString(resourceGroup().id)}'
    subnetId: subnetId
    logAnalyticsWorkspaceId: logAnalyticsWorkspaceId
    adminObjectId: adminObjectId
  }
}

// ============================================================================
// Outputs
// ============================================================================
output apimGatewayUrl string = apimModule.outputs.gatewayUrl
output keyVaultUri string = keyVaultModule.outputs.keyVaultUri
