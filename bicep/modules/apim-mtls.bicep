@description('Name of the API Management service.')
param name string

@description('Azure region for the service.')
param location string = resourceGroup().location

@description('Publisher display name.')
param publisherName string

@description('Publisher contact email.')
param publisherEmail string

@description('APIM SKU name, such as Developer or Premium.')
param skuName string = 'Developer'

@description('APIM SKU capacity.')
param skuCapacity int = 1

resource apim 'Microsoft.ApiManagement/service@2023-05-01-preview' = {
  name: name
  location: location
  sku: {
    name: skuName
    capacity: skuCapacity
  }
  properties: {
    publisherName: publisherName
    publisherEmail: publisherEmail
    publicNetworkAccess: 'Enabled'
  }
}

// Service-level policy requires client certificates for inbound requests.
resource mtlsPolicy 'Microsoft.ApiManagement/service/policies@2023-05-01-preview' = {
  parent: apim
  name: 'policy'
  properties: {
    format: 'rawxml'
    value: '<policies><inbound><base /><validate-client-certificate validate-revocation="true" validate-trust="true" validate-not-before="true" validate-not-after="true" /></inbound><backend><base /></backend><outbound><base /></outbound><on-error><base /></on-error></policies>'
  }
}

output apimId string = apim.id
