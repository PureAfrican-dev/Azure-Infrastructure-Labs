# Azure Infrastructure Labs

[![Bicep validation](https://github.com/PureAfrican-dev/Azure-Infrastructure-Labs/actions/workflows/validate.yml/badge.svg)](https://github.com/PureAfrican-dev/Azure-Infrastructure-Labs/actions/workflows/validate.yml)

**Lab 01 — segmented virtual network with Bicep**

This independent portfolio lab demonstrates infrastructure-as-code design, subnet planning, network security group (NSG) rule priorities and validation before change. It uses a fictional network and does not represent an employer's production architecture.

## Architecture

~~~text
LAB VNET  10.42.0.0/16

[App: 10.42.1.0/24] -- TCP 443 allowed --> [Data: 10.42.2.0/24]
   App NSG                                 Data NSG
   Deny other inbound                       Deny other inbound
~~~

The diagram describes intended policy, not observed traffic. The template creates a virtual network, two subnets and two associated NSGs. It creates no VMs, disks, public IP addresses, gateways, application endpoints, identities or credentials.

| Resource | Design intent |
| --- | --- |
| App subnet | 10.42.1.0/24; deny unsolicited inbound traffic |
| Data subnet | 10.42.2.0/24; accept TCP 443 from the app subnet, deny other inbound traffic |
| Resource tags | Identify resources as disposable portfolio lab artifacts |

## Source and validation

[main.bicep](main.bicep) is the resource-group scoped template. Before deployment, install the Azure CLI/Bicep tooling through an official distribution. Run compilation from the repository root:

~~~powershell
az bicep build --file main.bicep
~~~

For a future sandbox exercise, verify the selected subscription and use an **existing, authorized lab resource group**. Replace the placeholder only with a dedicated lab group that you own. What-if is a preview, not a deployment:

~~~powershell
$LabResourceGroup = '<your-existing-lab-resource-group>'
az account show --query '{name:name, id:id}' --output table
az deployment group what-if --resource-group $LabResourceGroup --template-file main.bicep --parameters prefix=portfolio-lab
~~~

Review the full preview for unexpected updates or deletions. Do not use a shared or production resource group. This repository does not automatically deploy or run these commands. Confirm applicable current Azure pricing and policies before provisioning anything.

## Verification checklist

- Confirm the VNet and subnet CIDRs do not overlap any connected network.
- Confirm each subnet has the intended NSG and review effective rules if test workloads are later added.
- Verify inbound rule priorities: the app-to-data HTTPS exception precedes the deny rule.
- Confirm no unplanned public IP, compute, privileged role assignment, gateway or paid service appears in what-if.
- If an isolated sandbox is explicitly deployed, verify expected connectivity and clean up only the lab resources after review.

## Scope and limitations

This is a network-segmentation illustration, not a production security baseline. It does not configure egress controls, routing, private DNS, monitoring, workload identity, TLS termination, or application authorization. NSGs control network flows; they do not validate the identity or authorization of a workload. Offline lint, compilation, and resource-scope assertions passed in the [initial GitHub Actions run](https://github.com/PureAfrican-dev/Azure-Infrastructure-Labs/actions/runs/51499421577). Azure what-if, real connectivity and deployment remain untested; no Azure resources have been deployed for this example.

## Profile

[Albert D. Timpo — GitHub](https://github.com/PureAfrican-dev) | [LinkedIn](https://www.linkedin.com/in/alberttimpo/)
