@description('Name of the Key Vault. Must be globally unique and 3-24 alphanumeric characters or hyphens.')
@minLength(3)
@maxLength(24)
param name string

@description('Azure region for the vault.')
param location string = resourceGroup().location

@description('Tenant ID that owns the vault.')
param tenantId string = subscription().tenantId

@description('Soft-delete retention period in days.')
@minValue(7)
@maxValue(90)
param softDeleteRetentionInDays int = 90

resource vault 'Microsoft.KeyVault/vaults@2023-07-01' = {
  name: name
  location: location
  properties: {
    tenantId: tenantId
    sku: {
      family: 'A'
      name: 'standard'
    }
    enableRbacAuthorization: true
    enableSoftDelete: true
    softDeleteRetentionInDays: softDeleteRetentionInDays
    enablePurgeProtection: true
    publicNetworkAccess: 'Disabled'
    networkAcls: {
      bypass: 'AzureServices'
      defaultAction: 'Deny'
    }
  }
}

output keyVaultId string = vault.id
output keyVaultUri string = vault.properties.vaultUri
