param location string = resourceGroup().location
param cosmosAccountName string
param workspaceName string

resource cosmosAccount 'Microsoft.DocumentDB/databaseAccounts@2023-04-15' = {
  name: cosmosAccountName
  location: location
  properties: {
    consistencyPolicy: {
      defaultConsistencyLevel: 'Session'
    }
    databaseAccountOfferType: 'Standard'
    // JD Requirement: Disable public network access
    publicNetworkAccess: 'Disabled'
    networkAclBypass: 'None'
  }
}

resource cosmosPrivateEndpoint 'Microsoft.Network/privateEndpoints@2023-04-01' = {
  name: '${cosmosAccountName}-pe'
  location: location
  properties: {
    subnet: {
      id: '/subscriptions/${subscription().subscriptionId}/resourceGroups/${resourceGroup().name}/providers/Microsoft.Network/virtualNetworks/vnet-name/subnets/subnet-name' // Replace with actual subnet ID param in production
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
