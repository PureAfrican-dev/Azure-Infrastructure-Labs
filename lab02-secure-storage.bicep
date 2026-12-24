targetScope = 'resourceGroup'

@description('Region for this isolated portfolio lab.')
param location string = resourceGroup().location

var suffix = uniqueString(resourceGroup().id, 'portfolio-secure-storage-v1')
var tags = {
  workload: 'portfolio-lab'
  environment: 'lab'
  purpose: 'secure-storage-and-least-privilege'
}

// Anonymous access, account keys, public networking and cross-tenant replication are disabled.
resource storage 'Microsoft.Storage/storageAccounts@2023-05-01' = {
  name: 'stlab${suffix}'
  location: location
  tags: tags
  kind: 'StorageV2'
  sku: {
    name: 'Standard_LRS'
  }
  properties: {
    accessTier: 'Hot'
    supportsHttpsTrafficOnly: true
    minimumTlsVersion: 'TLS1_2'
    allowBlobPublicAccess: false
    allowSharedKeyAccess: false
    defaultToOAuthAuthentication: true
    allowCrossTenantReplication: false
    publicNetworkAccess: 'Disabled'
    networkAcls: {
      bypass: 'None'
      defaultAction: 'Deny'
    }
    encryption: {
      keySource: 'Microsoft.Storage'
      services: {
        blob: {
          enabled: true
        }
      }
    }
  }
}

// Recovery controls for accidental deletion; these are not independent backups.
resource blobService 'Microsoft.Storage/storageAccounts/blobServices@2023-05-01' = {
  parent: storage
  name: 'default'
  properties: {
    isVersioningEnabled: true
    deleteRetentionPolicy: {
      enabled: true
      days: 14
    }
    containerDeleteRetentionPolicy: {
      enabled: true
      days: 14
    }
  }
}

resource container 'Microsoft.Storage/storageAccounts/blobServices/containers@2023-05-01' = {
  parent: blobService
  name: 'portfolio-data'
  properties: {
    publicAccess: 'None'
  }
}

// A dedicated workload identity receives a single built-in, read-only data role.
resource readerIdentity 'Microsoft.ManagedIdentity/userAssignedIdentities@2023-01-31' = {
  name: 'id-storage-reader-${suffix}'
  location: location
  tags: tags
}

var blobDataReaderRole = subscriptionResourceId('Microsoft.Authorization/roleDefinitions', '2a2b9908-6ea1-4ae2-8e65-a410df84e7d1')
resource readerAssignment 'Microsoft.Authorization/roleAssignments@2022-04-01' = {
  scope: container
  name: guid(container.id, readerIdentity.id, blobDataReaderRole)
  properties: {
    roleDefinitionId: blobDataReaderRole
    principalId: readerIdentity.properties.principalId
    principalType: 'ServicePrincipal'
  }
}

// Resource identifiers only; no keys, tokens, or secrets are returned.
output storageAccountName string = storage.name
output containerName string = container.name
output managedIdentityId string = readerIdentity.id
