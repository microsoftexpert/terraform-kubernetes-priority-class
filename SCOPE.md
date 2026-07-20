# SCOPE.md — terraform-kubernetes-priority-class

## Design intent
Wraps a single `kubernetes_priority_class_v1` keystone resource so a caller can provision a
cluster-wide scheduling PriorityClass with a typed, validated set of arguments, without
hand-writing the resource block. This is a standalone, cluster-scoped primitive — there is no
Pod-spec-bearing child collection and no `for_each` pattern in this module; every schema argument
(`value`, `description`, `global_default`, `preemption_policy`) is a flat, top-level scalar on the
resource itself, confirmed against the live provider schema.

## In scope
- `kubernetes_priority_class_v1` (single, keystone `this`)

## Out of scope / consumed by reference
- This module creates the PriorityClass object only. It does not create, modify, or otherwise touch
  any Pod, Deployment, StatefulSet, DaemonSet, Job, or CronJob that references it — those workload
  modules consume this module's `name` output as their own `priority_class_name` input (see
  `terraform-kubernetes-deployment`, `-stateful-set`, `-daemon-set`, `-job`, `-cron-job`).
- This module does not create or manage a `ResourceQuota` scoped to this PriorityClass — pairing a
  high-priority class with a `scope_selector`-based quota is a caller composition using
  `terraform-kubernetes-resource-quota`, not something this module bundles.
- No workload, RBAC, or networking resource is created here; this module's sole job is the
  PriorityClass object other workload modules reference by name.

## Consumes
This module has no cross-module inputs — like `terraform-kubernetes-namespace`, it is typically among
the earliest-created cluster-admin primitives and depends on no sibling module's output.

| Input | Type | Source module |
|---|---|---|
| *(none)* | — | — |

## 🔑 Required RBAC Permissions
Cluster-scoped `ClusterRole` (bound via `ClusterRoleBinding`) granting `get, list, watch, create,
update, patch, delete` on `priorityclasses` (`scheduling.k8s.io` API group) for the Terraform
execution identity. `PriorityClass` is itself a cluster-scoped object, so this cannot be satisfied
by a namespaced `Role` — it requires a `ClusterRole`, scoped narrowly to the `priorityclasses`
resource rather than a blanket `cluster-admin` binding.

## Kubernetes Prerequisites
None beyond a reachable cluster and a working provider `exec`/`config_path`/static-credential
configuration at the caller's root module. This module has no dependency on any CRD, admission
controller, or other in-cluster component — `scheduling.k8s.io/v1` `PriorityClass` is a core,
always-present API object on every conformant Kubernetes cluster (built in since Kubernetes 1.14).

Two prerequisites Terraform cannot verify at `plan` time and must be tracked operationally:
- **Global-default uniqueness.** Terraform has no visibility into `PriorityClass` objects created by
  other module instances, other state files, or `kubectl` directly. If this module's
  `global_default = true` and a different PriorityClass elsewhere in the cluster already carries
  `global_default = true`, this module's own `plan` still succeeds cleanly — the conflict is either
  silently resolved by the API server picking the smaller value as the effective default, or (per
  upstream behavior) surfaces only via cluster-side inspection, never as a Terraform-visible error.
  Track global-default ownership as a manual, cluster-wide inventory item outside Terraform.
- **Consuming workloads.** A workload module (`terraform-kubernetes-deployment` and siblings) that sets
  `priority_class_name` to a name this module has not yet created (or has since deleted) will `plan`
  clean — the field is a bare string reference, not a Terraform dependency — and only fail at that
  workload's own `apply`, as a Pod admission rejection.

## Emits
| Output | Description | Consumed by |
|---|---|---|
| name | metadata.name — **primary consumption path** | every Pod-spec-bearing workload module in this catalog (`priority_class_name` input) |
| id | Terraform resource id (the PriorityClass name; no namespace segment) | any module cross-referencing this PriorityClass |
| uid | Kubernetes API server UID, survives Terraform-side replace | audit/observability tooling |
| value | the rendered priority integer | reviewers/tooling confirming the numeric priority behind a given name without a second cluster lookup |

## Provider gotchas
- `metadata.name` is force-new — there is no in-place rename for a PriorityClass in the Kubernetes
  API, so renaming is always destroy + create. Any workload still referencing the old name by string
  loses that priority mapping the moment the old object is gone; Terraform does not track that
  reference as a dependency because `priority_class_name` is a bare string, not a resource reference.
- `global_default = true` is a **cross-object, cluster-wide invariant** the Kubernetes API enforces,
  not something Terraform's type system or this module's own `validation {}` blocks can see across
  separate module instances or state files. This is a deliberate design limitation of this module,
  not a gap intended to be closed in HCL — closing it would require a data source enumerating every
  PriorityClass in the cluster at plan time, cross-referenced against every other Terraform state
  file that might also be creating one, which is out of scope for a single reusable module.
- `value` is functionally immutable for already-scheduled Pods: changing it and re-`apply`-ing
  updates the object in place, but Kubernetes does not retroactively re-prioritize Pods that were
  already admitted under the old value.
- Caller-chosen `metadata.name` must not be prefixed `system-` — reserved for the two built-in
  PriorityClasses (`system-cluster-critical`, `system-node-critical`). This is an API-server-enforced
  naming convention, not a schema-level constraint, so a violation `plan`s clean and fails only at
  `apply`.

## Design decisions
No `for_each` child collection exists because `kubernetes_priority_class_v1` has no repeating nested
block in its schema — confirmed against the live provider schema, the resource is metadata plus four flat
scalar arguments. No `spec` object wrapper was introduced because the live schema itself has no
nested `spec` block on this resource (unlike `kubernetes_resource_quota_v1` or
`kubernetes_pod_disruption_budget_v1`); wrapping flat top-level arguments in a synthetic `spec`
object would misrepresent the actual API shape this library's "the type is the contract" principle
is built to mirror. The `global_default` cluster-wide uniqueness constraint is documented here and in
the README rather than "fixed," because no Terraform-only mechanism can express a constraint that
spans independent module calls and independent state files — the Kubernetes API server, not this
module, is the actual enforcement point (and even there, enforcement is a smallest-value fallback
rather than a hard rejection, per upstream docs).
