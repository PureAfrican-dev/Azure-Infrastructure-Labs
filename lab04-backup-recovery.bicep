targetScope = 'resourceGroup'

param location string = resourceGroup().location

resource vault 'Microsoft.RecoveryServices/vaults@2023-06-01' = {
  name: 'rsv-portfolio-${uniqueString(resourceGroup().id)}'
  location: location
  sku: {
    name: 'Standard'
    tier: 'Standard'
  }
  tags: {
    environment: 'lab'
    purpose: 'backup-and-restore-readiness'
  }
  properties: {
    publicNetworkAccess: 'Disabled'
    securitySettings: {
      softDeleteSettings: {
        softDeleteState: 'Enabled'
        softDeleteRetentionPeriodInDays: 14
      }
      // Unlocked for review; no irreversible immutability lock is applied.
      immutabilitySettings: {
        state: 'Unlocked'
      }
    }
  }
}

// Daily Azure VM policy; no VM is provisioned or enrolled in protection.
resource vmPolicy 'Microsoft.RecoveryServices/vaults/backupPolicies@2023-06-01' = {
  parent: vault
  name: 'portfolio-vm-daily'
  properties: {
    backupManagementType: 'AzureIaasVM'
    policyType: 'V1'
    timeZone: 'UTC'
    instantRpRetentionRangeInDays: 2
    schedulePolicy: {
      schedulePolicyType: 'SimpleSchedulePolicy'
      scheduleRunFrequency: 'Daily'
      scheduleRunTimes: [ '2026-01-01T02:00:00Z' ]
    }
    retentionPolicy: {
      retentionPolicyType: 'LongTermRetentionPolicy'
      dailySchedule: {
        retentionTimes: [ '2026-01-01T02:00:00Z' ]
        retentionDuration: {
          count: 30
          durationType: 'Days'
        }
      }
    }
  }
}

output vaultId string = vault.id
output backupPolicyId string = vmPolicy.id
