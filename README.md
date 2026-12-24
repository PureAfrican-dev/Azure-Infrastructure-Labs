# Azure Infrastructure Labs

[![Bicep validation](https://github.com/PureAfrican-dev/Azure-Infrastructure-Labs/actions/workflows/validate.yml/badge.svg)](https://github.com/PureAfrican-dev/Azure-Infrastructure-Labs/actions/workflows/validate.yml)

I'm expanding my Azure administration experience into infrastructure as code. These five AI-assisted practice examples use Bicep to explore network design, access control, monitoring, backup policies and governance. They are fictional labs, not production templates. [Offline validation results](https://github.com/PureAfrican-dev/Azure-Infrastructure-Labs/actions/runs/51501363144).

## Lab index

| Lab | Focus | Source |
| --- | --- | --- |
| 01 | [Segmented networking](#lab-01--segmented-virtual-network-with-bicep) | [main.bicep](main.bicep) |
| 02 | [Secure storage and identity](#lab-02--secure-azure-storage-and-workload-identity) | [Bicep](lab02-secure-storage.bicep) |
| 03 | [Monitoring and observability](#lab-03--monitoring-and-observability) | [Bicep](lab03-monitoring.bicep) |
| 04 | [Backup and disaster recovery](#lab-04--backup-and-disaster-recovery-readiness) | [Bicep](lab04-backup-recovery.bicep) |
| 05 | [Staged governance](#lab-05--azure-policy-and-staged-governance) | [Bicep](lab05-policy-governance.bicep) |

## Lab 01 — segmented virtual network with Bicep

The focus here is subnet planning and network security group (NSG) rule priorities. The template shows a simple segmented network with an explicit HTTPS exception.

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

## Lab 03 — monitoring and observability

[Source: lab03-monitoring.bicep](lab03-monitoring.bicep) · [Expanded CI run](https://github.com/PureAfrican-dev/Azure-Infrastructure-Labs/actions/runs/51501363144)

When troubleshooting access or service health issues, logs help narrow down the cause. This example explores collecting storage diagnostics and querying access failures.

The template creates a Log Analytics workspace (30-day retention, local authentication disabled, resource-context permissions supported) and routes read, write and delete logs from an explicitly named **existing Lab 02 blob service** into the resource-specific StorageBlobLogs table. It sets a 1 GB daily workspace ingestion cap as an intentional lab safeguard, not a spending guarantee; logs can be delayed or lost when a cap is reached. Public ingestion and query network controls remain at service defaults and need separate private-access design for production. No real account or log data is included.

### KQL investigation examples

**Access errors and service pressure by 15-minute window** (live query only after logs arrive):

~~~kusto
let lookback = 24h;
StorageBlobLogs
| where TimeGenerated >= ago(lookback)
| extend HttpStatus = toint(StatusCode)
| summarize Requests = count(), Forbidden = countif(HttpStatus == 403),
    ServicePressure = countif(HttpStatus in (429, 503)) by bin(TimeGenerated, 15m), OperationName
| order by TimeGenerated desc
~~~

**Detect attempted anonymous access** (alert candidate, not a deployed rule):

~~~kusto
StorageBlobLogs
| where TimeGenerated >= ago(1h)
| where AuthenticationType =~ 'Anonymous'
| summarize Attempts = count() by bin(TimeGenerated, 15m), OperationName
| where Attempts >= 5
~~~

Five events is an illustrative starting threshold, not a measured anomaly. Confirm baseline, expected automation, false positives, affected operation, and escalation owners before creating an alert. No action group, external destination, or alert recipient is provisioned.

### Incident triage runbook

1. Establish incident window, impacted workload, scope and recent change history; verify data is arriving before interpreting missing logs.
2. Separate access failures from service pressure. Check identity, RBAC scope, private DNS and connectivity for access issues; correlate throttling with workload patterns and service health.
3. Compare against prior time windows; review the actual authorized logs privately and keep customer identifiers out of public evidence.
4. Record cause, mitigation and validation. In a separately authorized sandbox, confirm expected successful reads, denied writes and log ingestion, then tune alerts and document the effect.

Local compilation: `az bicep build --file lab03-monitoring.bicep`. Diagnostic configuration must target a disposable storage account in the same authorized resource group; verify name and scope with what-if before approval. KQL examples were not executed against a live Log Analytics workspace.

Microsoft Learn: [Workspace resource](https://learn.microsoft.com/en-us/azure/templates/microsoft.operationalinsights/2023-09-01/workspaces) · [Storage log categories](https://learn.microsoft.com/en-us/azure/azure-monitor/reference/supported-logs/microsoft-storage-storageaccounts-blobservices-logs) · [StorageBlobLogs schema](https://learn.microsoft.com/en-us/azure/azure-monitor/reference/tables/storagebloblogs)

## Lab 04 — backup and disaster recovery readiness

[Source: lab04-backup-recovery.bicep](lab04-backup-recovery.bicep) · [Expanded CI run](https://github.com/PureAfrican-dev/Azure-Infrastructure-Labs/actions/runs/51501363144)

Recovering files after a server failure taught me why restore testing matters. This example explores Azure VM backup policy configuration and what a future recovery exercise should verify.

| Design choice | Lab value |
| --- | --- |
| Vault | Recovery Services vault; public network access disabled |
| Backup schedule | Daily at 02:00 UTC |
| Retention | 30-day retention for daily recovery points; 2-day instant-restore snapshot retention (policy configuration only) |
| Vault safeguards | Soft delete enabled for 14 days; immutability enabled in Unlocked mode for review |
| RPO / RTO | Illustrative targets: 24-hour RPO / 4-hour RTO; neither is measured |
| Scope | Vault and backup policy only; no VM, protected item, restore, or irreversible lock |

### Recovery exercise runbook

1. Identify the service owner, business impact and expected RPO/RTO. Preserve incident evidence, isolate affected systems, and select a known-good recovery point after confirming potential compromise and data integrity.
2. Review the backup job and recovery point age. Record the point used and actual estimated data loss; never infer restore viability from the success status alone.
3. With a separate approved sandbox, restore to a new isolated resource, not over the source. Select the appropriate workload-specific recovery method; domain controllers and other stateful services require their own supported procedures.
4. Validate integrity against expected files and application behavior, networking, access controls, secrets rotation as applicable, and owner acceptance. Measure recovery elapsed time from exercise start to service acceptance.
5. Document gaps, escalation and rollback. Only after acceptance and retention review should authorized lab resources be cleaned up.

Local compilation: `az bicep build --file lab04-backup-recovery.bicep`. Before deployment select and explicitly verify vault storage redundancy, cross-region restore requirements and supported regions, private connectivity, backup pricing, recovery permissions and reporting. No regional failover, backup job or restore has been performed. Immutability is not locked; a later lock would be a separate consequential decision.

Microsoft Learn: [Recovery Services vault resource](https://learn.microsoft.com/en-us/azure/templates/microsoft.recoveryservices/2023-06-01/vaults) · [VM backup policy reference](https://learn.microsoft.com/en-us/azure/templates/microsoft.recoveryservices/2023-06-01/vaults/backuppolicies)

## Lab 05 — Azure Policy and staged governance

[Source: lab05-policy-governance.bicep](lab05-policy-governance.bicep) · [Expanded CI run](https://github.com/PureAfrican-dev/Azure-Infrastructure-Labs/actions/runs/51501363144)

I prefer to review the impact of a security control before enforcing it broadly. This example explores assigning Azure Policy in non-enforcing mode first.

The resource-group-scoped template assigns Microsoft's built-in Allowed locations policy using a caller-supplied approved region list (default: the lab resource group's location). Enforcement mode is **DoNotEnforce** so a future assignment evaluates compliance without denying creates or updates. It creates no policy identity, remediation task, role assignment or broader-scope policy.

### Governance rollout runbook

1. Define control objective, target scope, approved regions, owners and exceptions. Check existing assignments and inheritance before making any change.
2. Compile the template and inspect the generated assignment scope and enforcement mode; run an authorized lab what-if only after confirming subscription and resource group.
3. After an independently approved non-enforcing assignment, review actual compliance results and allow time for evaluation. Investigate each finding; a noncompliant result requires context, not automatic remediation.
4. Document business exceptions and evidence, agree on a pilot and rollback, and obtain approval before changing policy enforcement. Review impact to existing workloads and future deployment pipelines.
5. Measure compliance trend and operational impact. This portfolio does not change enforcement or deploy a policy.

Local compilation: `az bicep build --file lab05-policy-governance.bicep`. The Azure Policy compliance engine has not been run; only offline template validation is provided.

Microsoft Learn: [Policy assignment structure](https://learn.microsoft.com/en-us/azure/governance/policy/concepts/assignment-structure) · [Built-in policy example](https://learn.microsoft.com/en-us/azure/governance/policy/tutorials/create-and-manage)

## Reproducibility and deployment boundaries

Every Bicep file is compiled and inspected by the [GitHub Actions workflow](https://github.com/PureAfrican-dev/Azure-Infrastructure-Labs/actions/workflows/validate.yml). The workflow has read-only repository permissions and requires no Azure credentials. It does not run what-if, grant access, trigger alerts, enroll workloads, apply governance enforcement, or deploy resources. The badge reflects the latest actual run. These are learning exercises. No templates have been deployed to Azure, and live connectivity, log queries, recovery, and compliance evaluation remain untested.

## Profile

[Albert D. Timpo — GitHub](https://github.com/PureAfrican-dev) | [LinkedIn](https://www.linkedin.com/in/alberttimpo/)
