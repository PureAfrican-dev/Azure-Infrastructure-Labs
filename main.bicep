// Synthetic portfolio lab: two subnets and explicit data-tier ingress rules.
// No compute, public IP addresses, or application endpoints are provisioned.
targetScope = 'resourceGroup'

@description('Resource name prefix; use a short lowercase alphanumeric name with optional hyphens.')
@minLength(3)
@maxLength(24)
param prefix string = 'portfolio-lab'

@description('Location of the example resources.')
param location string = resourceGroup().location

var vnetCidr = '10.42.0.0/16'
var appCidr = '10.42.1.0/24'
var dataCidr = '10.42.2.0/24'
var labTags = {
  environment: 'sandbox'
  purpose: 'portfolio-network-lab'
}

resource dataNsg 'Microsoft.Network/networkSecurityGroups@2023-09-01' = {
  name: '${prefix}-data-nsg'
  location: location
  tags: labTags
  properties: {
    securityRules: [
      {
        name: 'AllowAppSubnetHttps'
        properties: {
          priority: 100
          direction: 'Inbound'
          access: 'Allow'
          protocol: 'Tcp'
          sourceAddressPrefix: appCidr
          sourcePortRange: '*'
          destinationAddressPrefix: dataCidr
          destinationPortRange: '443'
          description: 'Illustrate app-to-data HTTPS access only.'
        }
      }
      {
        name: 'DenyOtherDataIngress'
        properties: {
          priority: 200
          direction: 'Inbound'
          access: 'Deny'
          protocol: '*'
          sourceAddressPrefix: '*'
          sourcePortRange: '*'
          destinationAddressPrefix: '*'
          destinationPortRange: '*'
          description: 'Deny other inbound flows before default NSG rules.'
        }
      }
    ]
  }
}

resource appNsg 'Microsoft.Network/networkSecurityGroups@2023-09-01' = {
  name: '${prefix}-app-nsg'
  location: location
  tags: labTags
  properties: {
    securityRules: [
      {
        name: 'DenyUnsolicitedAppIngress'
        properties: {
          priority: 100
          direction: 'Inbound'
          access: 'Deny'
          protocol: '*'
          sourceAddressPrefix: '*'
          sourcePortRange: '*'
          destinationAddressPrefix: '*'
          destinationPortRange: '*'
          description: 'No workload or inbound application endpoint is deployed in this lab.'
        }
      }
    ]
  }
}

resource vnet 'Microsoft.Network/virtualNetworks@2023-09-01' = {
  name: '${prefix}-vnet'
  location: location
  tags: labTags
  properties: {
    addressSpace: {
      addressPrefixes: [vnetCidr]
    }
    subnets: [
      {
        name: 'app'
        properties: {
          addressPrefix: appCidr
          networkSecurityGroup: { id: appNsg.id }
        }
      }
      {
        name: 'data'
        properties: {
          addressPrefix: dataCidr
          networkSecurityGroup: { id: dataNsg.id }
        }
      }
    ]
  }
}

output virtualNetworkId string = vnet.id
output appSubnetId string = resourceId('Microsoft.Network/virtualNetworks/subnets', vnet.name, 'app')
output dataSubnetId string = resourceId('Microsoft.Network/virtualNetworks/subnets', vnet.name, 'data')
output dataNetworkSecurityGroupId string = dataNsg.id
