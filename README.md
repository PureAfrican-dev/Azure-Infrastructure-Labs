# Azure Infrastructure Labs

[![Bicep validation](https://github.com/PureAfrican-dev/Azure-Infrastructure-Labs/actions/workflows/validate.yml/badge.svg)](https://github.com/PureAfrican-dev/Azure-Infrastructure-Labs/actions/workflows/validate.yml)

**Portfolio labs**: [Lab 01 — segmented networking](#lab-01--segmented-virtual-network-with-bicep) · [Lab 02 — secure storage and managed identity](#lab-02--secure-azure-storage-and-workload-identity)

## Lab 01 — segmented virtual network with Bicep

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

## Lab 02 — secure Azure Storage and workload identity

[Source: lab02-secure-storage.bicep](lab02-secure-storage.bicep) · [CI validation run](https://github.com/PureAfrican-dev/Azure-Infrastructure-Labs/actions/runs/51500306649)

**Objective:** design a deny-by-default blob storage baseline that separates network access, data authorization, and recovery controls. This is an isolated, fictional lab, not an employer deployment.

~~~text
Microsoft Entra ID
  User-assigned managed identity
             |
             | Storage Blob Data Reader (container scope)
             v
Storage account --> portfolio-data container
  Public networking OFF | Shared Key OFF | Anonymous blob access OFF
  HTTPS only | TLS 1.2 minimum | Encryption at rest
  Blob versioning + 14-day blob/container soft delete
~~~

| Control | Design decision |
| --- | --- |
| Network boundary | Public network access disabled; default deny and no firewall bypass. A private endpoint and correctly linked private DNS are required for a future authorized data-path test. |
| Authentication | Microsoft Entra ID managed identity; Shared Key and anonymous access disabled. OAuth is the default UX choice, not a replacement for enforced RBAC. |
| Authorization | One Storage Blob Data Reader assignment to the lab identity scoped to the single container. No Owner, Contributor or subscription-level role is created. |
| Transport and data protection | HTTPS only, minimum TLS 1.2, Microsoft-managed encryption keys, cross-tenant replication disabled. |
| Recovery | Blob versioning, 14-day blob and container soft delete. This is not independent backup or regional disaster recovery. |
| Governance | Deterministic naming and workload, environment and purpose tags; the ARM resource type allowlist and security properties are asserted by CI. Standard LRS is a low-complexity lab choice, not a resilience recommendation for all workloads. |

### Validate locally

~~~powershell
az bicep build --file lab02-secure-storage.bicep
~~~

The GitHub Actions job lints and compiles the template offline, then checks the exact five resource types, access restrictions, recovery options, output scope and container-scoped reader assignment in the generated ARM JSON. [View the run](https://github.com/PureAfrican-dev/Azure-Infrastructure-Labs/actions/runs/51500306649) for its actual result. No subscription credentials or Azure deployment are used by CI.

### Before any real deployment

- Use a dedicated, authorized lab resource group in the intended subscription. Review Azure Policy, naming, region and cost constraints, and run an Azure deployment what-if before approval.
- Role assignment creation requires the deployer to have the appropriate role assignment permission at the target scope. The template does not change the deployer's own access.
- Before attaching this managed identity to a workload, validate the private endpoint and DNS design. The default template intentionally creates no network path to the blob service and no compute workload; it is not a functioning data-access demo.
- In a separately approved deployment, verify successful read access from the intended workload, denied write/delete actions, and denied public access. Confirm no unintended broader permissions or network bypasses. Test recovery within retention limits.
- Version retention, private endpoints, data storage and operations can incur costs. No resources have been deployed and no live access tests have been performed.

Microsoft Learn: [Storage resource reference](https://learn.microsoft.com/en-us/azure/templates/Microsoft.Storage/storageAccounts) · [Storage network security design](https://learn.microsoft.com/en-us/troubleshoot/azure/azure-storage/blobs/networking/best-practices-for-storage-network-security)

## Profile

[Albert D. Timpo — GitHub](https://github.com/PureAfrican-dev) | [LinkedIn](https://www.linkedin.com/in/alberttimpo/)
