targetScope = 'resourceGroup'

@description('Approved Azure regions for this dedicated portfolio resource group.')
@minLength(1)
param allowedLocations array = [resourceGroup().location]

// Built-in Allowed locations. Evaluate compliance first; this template never enforces denial.
resource locationReview 'Microsoft.Authorization/policyAssignments@2024-04-01' = {
  name: 'portfolio-location-review'
  properties: {
    displayName: 'Portfolio lab - review allowed locations'
    description: 'Evaluate resources before an explicitly approved policy enforcement change.'
    policyDefinitionId: tenantResourceId('Microsoft.Authorization/policyDefinitions', 'e56962a6-4747-49cd-b67b-bf8b01975c4c')
    enforcementMode: 'DoNotEnforce'
    parameters: {
      listOfAllowedLocations: {
        value: allowedLocations
      }
    }
    metadata: {
      category: 'Locations'
      environment: 'lab'
    }
    nonComplianceMessages: [
      { message: 'Review resource location against the approved lab region list before remediation.' }
    ]
  }
}

output policyAssignmentId string = locationReview.id
