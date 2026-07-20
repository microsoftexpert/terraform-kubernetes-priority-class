# ☸️ Kubernetes **PriorityClass** Terraform Module

> Provisions a single, cluster-scoped Kubernetes PriorityClass (`kubernetes_priority_class_v1`) with
> a typed, validated set of scheduling-priority arguments. Targets `hashicorp/kubernetes ~> 3.2`.

## Badge row

![Terraform](https://img.shields.io/badge/Terraform-%3E%3D1.12.0-7B42BC)
![Provider](https://img.shields.io/badge/kubernetes-~%3E3.2-326CE5)
![Module Version](https://img.shields.io/badge/module-v1.0.0-1F6FEB)
![Module Type](https://img.shields.io/badge/type-standalone-8957E5)
![Resources](https://img.shields.io/badge/resources-1_keystone-2E7D32)
![Posture](https://img.shields.io/badge/posture-plan--only-1A2C4E)

## 🧩 Overview

- Manages exactly one `kubernetes_priority_class_v1` keystone resource named `this`.
- **Cluster-scoped, not namespaced** — unlike most modules in this library, this resource's
 `metadata` object carries no `namespace` field at all. `PriorityClass` has no parent namespace in
 the Kubernetes API, the same as `terraform-kubernetes-namespace` and `terraform-kubernetes-storage-class`.
- Exposes the resource's four flat, top-level scalar arguments directly — `value` (required),
 `description`, `global_default`, `preemption_policy` — with no synthetic `spec` wrapper, because
 the live schema itself has none.
- `value` is validated to be a whole integer no greater than 1,000,000,000 (1 billion); larger values
 are reserved upstream for the two built-in system-critical PriorityClasses.
- `global_default` defaults `false`, matching the upstream API default. At most one PriorityClass in
 the **entire cluster** should ever set this `true` — a cross-object invariant this module cannot
 see or enforce across separate module calls (see "🧠 Architecture Notes").
- `preemption_policy` defaults `"PreemptLowerPriority"` (the upstream API's own documented default)
 and is validated against the closed two-value enum (`PreemptLowerPriority` | `Never`).
- Has no repeating/`for_each`-shaped child collection — confirmed against the live provider schema that
 this resource's schema has no nested, repeating block of any kind.

> 💡 **Why it matters:** scheduling priority is one of the few Kubernetes primitives that changes
> *how* the scheduler and kubelet behave under resource pressure, not just *what* gets created. A
> Pod carrying the wrong PriorityClass — or a PriorityClass with a value too close to the reserved
> system range, or a second accidental `global_default` — can silently starve or evict workloads
> that were never supposed to be at risk. This module makes the priority integer and its two
> optional behavioral knobs (`global_default`, `preemption_policy`) explicit, typed, and validated
> inputs rather than magic numbers scattered across Pod specs.

---

## ❤️ Support this project

If these Terraform modules have been helpful to you or your organization, I'd appreciate your support in any of the following ways:

- ⭐ **Star this repository** to help others discover this Terraform module.
- 🤝 **Connect with me on LinkedIn:** [linkedin.com/in/microsoftexpert](https://www.linkedin.com/in/microsoftexpert)
- ☕ **Buy me a coffee:** [buymeacoffee.com/microsoftexpert](https://buymeacoffee.com/microsoftexpert)

Whether it's a star, a professional connection, or a coffee, every gesture helps keep these modules actively maintained and continually improving. Thank you for being part of the community!

---

## 🗺️ Where this fits

```mermaid
flowchart LR
 PC["terraform-kubernetes-priority-class"]:::thisModule
 K8SPC["Kubernetes PriorityClass (cluster-scoped object)"]:::keystone
 PC -->|"creates"| K8SPC

 DEP["terraform-kubernetes-deployment"]:::sibling
 STS["terraform-kubernetes-stateful-set"]:::sibling
 DS["terraform-kubernetes-daemon-set"]:::sibling
 JOB["terraform-kubernetes-job"]:::sibling
 CJ["terraform-kubernetes-cron-job"]:::sibling

 PC -->|"name to priority_class_name"| DEP
 PC -->|"name to priority_class_name"| STS
 PC -->|"name to priority_class_name"| DS
 PC -->|"name to priority_class_name"| JOB
 PC -->|"name to priority_class_name"| CJ

 classDef thisModule fill:#326CE5,color:#FFFFFF,stroke:#1A2C4E,stroke-width:2px
 classDef keystone fill:#1A2C4E,color:#FFFFFF,stroke:#1A2C4E,stroke-width:2px
 classDef sibling fill:#E8EAED,color:#1A2C4E,stroke:#9AA5B1,stroke-width:1px
```

*Validated via the Mermaid Chart MCP before embedding (`valid: true`).* This module's sibling
relationship is thin by design — a single edge type (`name` to `priority_class_name`), repeated
against every Pod-spec-bearing workload module in the catalog. Like `terraform-kubernetes-namespace`,
it is typically among the earliest-created cluster-admin primitives: it depends on no sibling
module's output, and every workload module that wants a non-default scheduling priority depends on
it instead. Terraform models none of the five edges above as a data dependency — `priority_class_name`
is a bare string on the consuming module, not a resource reference — so ordering across separate
`module` blocks is the caller's responsibility (see "🔍 Troubleshooting").

## 🧬 What this builds

```mermaid
flowchart TB
 subgraph MOD["terraform-kubernetes-priority-class"]
 META["var.metadata: name, labels, annotations"]
 VAL["var.value"]
 DESC["var.description"]
 GD["var.global_default"]
 PP["var.preemption_policy"]
 RES["kubernetes_priority_class_v1.this"]:::keystone
 META --> RES
 VAL --> RES
 DESC --> RES
 GD --> RES
 PP --> RES
 end

 style MOD fill:#326CE5,color:#FFFFFF,stroke:#1A2C4E,stroke-width:2px

 RES -->|"id"| OUT_ID["output: id"]:::io
 RES -->|"uid"| OUT_UID["output: uid"]:::io
 RES -->|"name"| OUT_NAME["output: name"]:::io
 RES -->|"value"| OUT_VALUE["output: value"]:::io

 OUT_NAME -->|"priority_class_name"| SIB["Pod-spec-bearing workload module"]:::sibling

 classDef keystone fill:#1A2C4E,color:#FFFFFF,stroke:#1A2C4E,stroke-width:2px
 classDef io fill:#F5F6F7,color:#1A2C4E,stroke:#9AA5B1,stroke-width:1px
 classDef sibling fill:#E8EAED,color:#1A2C4E,stroke:#9AA5B1,stroke-width:1px
```

*Validated via the Mermaid Chart MCP before embedding (`valid: true`).*

**Resource inventory:** 1 resource (`kubernetes_priority_class_v1.this`), zero `dynamic` blocks —
every argument is a direct scalar assignment, since the live provider schema confirmed no repeating
nested block exists anywhere in this resource's schema. No namespace appears in either the inputs
or the outputs, since this resource is cluster-scoped.

## ✅ Provider / Versions

| Requirement | Value |
|---|---|
| Terraform | `>= 1.12.0` |
| `hashicorp/kubernetes` | `~> 3.2` (installed during validation: `3.2.1`) |
| Provider configuration | None in this module — the caller configures cluster auth (`host`/`exec`/`config_path`) at the root module |

**Schema notes that bite** (verified against the live `hashicorp/kubernetes ~> 3.2` (`3.2.1`) schema
for `kubernetes_priority_class_v1`):

- `metadata` has **no `namespace` field at all** on this resource — confirmed the nested metadata
 schema exposes only `name`, `labels`, `annotations`, `generate_name` (settable) plus
 `generation`/`resource_version`/`uid` (read-only). This resource's own docstring states "A
 PriorityClass is a non-namespaced object" — unlike every namespaced sibling module in this
 library.
- `value`, `description`, `global_default`, and `preemption_policy` are all flat, top-level scalar
 resource arguments — there is no nested `spec` block, unlike `kubernetes_resource_quota_v1` or
 `kubernetes_pod_disruption_budget_v1`. This module deliberately mirrors that flat shape rather than
 synthesizing a `spec` wrapper the API does not have.
- `global_default`'s cluster-wide uniqueness constraint — **at most one PriorityClass cluster-wide
 may set `global_default = true`** — is enforced by the Kubernetes API server, not the Terraform
 provider or this module. The schema types `global_default` as a plain `Boolean` with no
 cross-object awareness; Terraform cannot preview a conflicting second `global_default = true`
 elsewhere in the cluster at `plan` time, because it has no visibility into PriorityClass objects
 created by other module instances or other state files. Per the upstream docs, if more than one
 ends up `true`, the API server falls back to the *smallest* such value as the effective default —
 a silent degradation, not a hard `apply`-time rejection, which makes this misconfiguration easy to
 miss without a manual cluster-wide inventory.
- `value` has no schema-level upper-bound enum (it is typed as a plain `Number`), but the upstream
 Kubernetes API reserves any value above 1,000,000,000 (1 billion) for the two built-in
 system-critical PriorityClasses (`system-cluster-critical`, `system-node-critical`) and rejects a
 caller-created PriorityClass that exceeds it. This module adds its own `validation {}` block
 enforcing that ceiling (plus a whole-integer check) since the type system alone cannot express it.
- `preemption_policy` is typed as a plain `String` in the schema — "One of Never,
 PreemptLowerPriority. Defaults to PreemptLowerPriority if unset." This module bakes in that exact
 default and validates the closed two-value set.
- `metadata.name` is documented "must be unique. Cannot be updated." — force-new, no in-place rename.
 Names prefixed `system-` are reserved by the API server for the two built-in PriorityClasses; this
 is an apply-time-only rejection, not a schema-level constraint.
- This resource's schema defines **no `timeouts` block at all** — confirmed against the live
 provider schema, unlike `kubernetes_namespace_v1` (delete-only) or
 `kubernetes_resource_quota_v1` (create/update-only). No `timeouts` variable is modeled in this
 module for that reason, per this suite's convention.

## 🔑 Required RBAC Permissions

Cluster-scoped `ClusterRole` (bound via `ClusterRoleBinding`) granting `get, list, watch, create,
update, patch, delete` on `priorityclasses` (`scheduling.k8s.io` API group) for the Terraform
execution identity. `PriorityClass` is itself cluster-scoped, so a namespaced `Role` cannot satisfy
this — see `SCOPE.md` for the full statement and rationale against a blanket `cluster-admin` binding.

## Kubernetes Prerequisites

None beyond a reachable cluster and a working provider `exec`/`config_path`/static-credential
configuration at the caller's root module — `scheduling.k8s.io/v1` `PriorityClass` is a core,
always-present API object (built in since Kubernetes 1.14), with no CRD or admission-controller
dependency. Terraform cannot detect a pre-existing `global_default = true` PriorityClass elsewhere in
the cluster before `apply` — a second global-default declaration `plan`s clean and is resolved (or
silently degrades, per upstream fallback behavior) only at `apply`/cluster-admission time. See
`SCOPE.md`.

## 📁 Module Structure

```
terraform-kubernetes-priority-class/
├── providers.tf # Terraform/provider version pins; no provider "kubernetes" {} block
├── variables.tf # metadata, value, global_default, description, preemption_policy
├── main.tf # kubernetes_priority_class_v1.this
├── outputs.tf # id, uid, name, value
├── README.md # this file
├── SCOPE.md # RBAC, prerequisites, consumes/emits, provider gotchas
└── examples/
```

## ⚙️ Quick Start

The caller configures the `kubernetes` provider block (including `exec` auth) before invoking this
module — this module never configures its own provider.

```hcl
module "priority_class" {
  source = "git::https://github.com/microsoftexpert/terraform-kubernetes-priority-class.git?ref=v1.0.0"

  metadata = {
    name = "high-priority"
  }

  value = 100000
}
```

## 🔌 Cross-Module Contract

**Consumes**

| Input | Type | Source module |
|---|---|---|
| *(none)* | — | this module has no cross-module inputs; it is a foundational cluster-admin primitive, like `terraform-kubernetes-namespace` |

**Emits**

| Output | Description | Consumed by |
|---|---|---|
| `name` | `metadata.name` — **primary_output** | every Pod-spec-bearing workload module in this catalog (`priority_class_name` input): `terraform-kubernetes-deployment`, `-stateful-set`, `-daemon-set`, `-job`, `-cron-job` |
| `id` | Terraform resource id (the PriorityClass name; no namespace segment) | any module cross-referencing this PriorityClass |
| `uid` | Kubernetes API server UID, survives a Terraform-side replace | audit/observability tooling |
| `value` | the rendered priority integer | reviewers/tooling confirming the numeric priority behind a given name without a second cluster lookup |

## 📚 Example Library

<details><summary><strong>1 · Minimal PriorityClass — required fields only</strong></summary>

The smallest valid call — `metadata.name` and `value` are the only required inputs.

```hcl
module "priority_class" {
  source = "git::https://github.com/microsoftexpert/terraform-kubernetes-priority-class.git?ref=v1.0.0"

  metadata = {
    name = "batch-default"
  }

  value = 1000
}
```

> ℹ️ `global_default` defaults `false`, `preemption_policy` defaults `"PreemptLowerPriority"`, and
> `description` defaults `null` — all matching the upstream Kubernetes API's own defaults.
</details>

<details><summary><strong>2 · Mid-tier priority with a descriptive guideline string</strong></summary>

```hcl
module "priority_class" {
  source = "git::https://github.com/microsoftexpert/terraform-kubernetes-priority-class.git?ref=v1.0.0"

  metadata = {
    name = "member-portal-standard"
  }

  value       = 500000
  description = "Standard priority for member-portal request-serving workloads. Do not use for batch or best-effort jobs."
}
```

> 💡 `description` is surfaced verbatim by `kubectl describe priorityclass member-portal-standard` —
> use it to record intended usage so a future caller doesn't have to guess from the value alone.
</details>

<details><summary><strong>3 · Low / best-effort priority for batch and sandbox workloads</strong></summary>

```hcl
module "priority_class" {
  source = "git::https://github.com/microsoftexpert/terraform-kubernetes-priority-class.git?ref=v1.0.0"

  metadata = {
    name = "batch-best-effort"
  }

  value       = 100
  description = "Lowest-tier priority for sandbox and best-effort batch analytics. First to be preempted under node pressure."
}
```
</details>

<details><summary><strong>4 · Negative value for genuinely deprioritized workloads</strong></summary>

```hcl
module "priority_class" {
  source = "git::https://github.com/microsoftexpert/terraform-kubernetes-priority-class.git?ref=v1.0.0"

  metadata = {
    name = "sandbox-scratch"
  }

  value       = -1000
  description = "Scratch/experimental workloads only — always preempted first, including ahead of Pods with no PriorityClass at all."
}
```

> ℹ️ A negative `value` is legal per the live schema (`Number`, no lower-bound enum) — any Pod using
> the cluster's implicit default priority (0, when no PriorityClass and no `global_default` applies)
> outranks this class.
</details>

<details><summary><strong>5 · High priority, deliberately kept well clear of the reserved system range</strong></summary>

```hcl
module "priority_class" {
  source = "git::https://github.com/microsoftexpert/terraform-kubernetes-priority-class.git?ref=v1.0.0"

  metadata = {
    name = "core-banking-adjacent-high-priority"
  }

  value       = 900000000
  description = "High priority for core-banking-adjacent workloads that must win scheduling contention against everything except system-critical Pods."
}
```

> ⚠️ `900,000,000` is comfortably under the 1,000,000,000 ceiling this module's `validation {}` block
> enforces, leaving headroom before the upstream-reserved system-critical range. Prefer a value with
> visible headroom like this one over `999,999,999` — the closer a caller-defined value sits to the
> ceiling, the easier it is to accidentally collide with it on a future edit.
</details>

<details><summary><strong>6 · `preemption_policy = "Never"` — queue politely instead of evicting</strong></summary>

```hcl
module "priority_class" {
  source = "git::https://github.com/microsoftexpert/terraform-kubernetes-priority-class.git?ref=v1.0.0"

  metadata = {
    name = "reporting-high-no-preempt"
  }

  value             = 750000
  preemption_policy = "Never"
  description       = "High-priority reporting jobs that should wait for capacity rather than evict already-running lower-priority Pods."
}
```

> 💡 Pods carrying this PriorityClass still jump ahead of lower-priority Pods in the scheduling
> queue — they simply never force out an already-running Pod to make room, unlike the upstream
> default (`PreemptLowerPriority`).
</details>

<details><summary><strong>7 · `preemption_policy` explicitly restated as the default</strong></summary>

```hcl
module "priority_class" {
  source = "git::https://github.com/microsoftexpert/terraform-kubernetes-priority-class.git?ref=v1.0.0"

  metadata = {
    name = "member-services-preempting"
  }

  value             = 400000
  preemption_policy = "PreemptLowerPriority"
}
```

> ℹ️ Identical behavior to Example 1 (which omits the field) — included here to show the explicit
> spelling for callers who prefer to state every field rather than rely on this module's baked-in
> default.
</details>

<details><summary><strong>8 · ⚠️ `global_default = true` — cluster-wide uniqueness caveat</strong></summary>

```hcl
module "priority_class_default" {
  source = "git::https://github.com/microsoftexpert/terraform-kubernetes-priority-class.git?ref=v1.0.0"

  metadata = {
    name = "cluster-default-priority"
  }

  value          = 10000
  global_default = true
  description    = "The cluster's single global-default PriorityClass for Pods that set no priority_class_name."
}
```

> ⚠️ **At most one PriorityClass in the entire cluster should ever set `global_default = true`.**
> This module's own `plan`/`validate` for this call succeeds cleanly regardless of what else already
> exists cluster-wide — Terraform has no visibility into PriorityClass objects created by other
> module instances, other state files, or `kubectl` directly. If a second `global_default = true`
> object already exists, the Kubernetes API server resolves the conflict by falling back to the
> *smallest* such value as the effective default (a silent degradation, not a hard rejection) — see
> "🧠 Architecture Notes" and `SCOPE.md`. Maintain a manual, cluster-wide inventory of which single
> PriorityClass owns this flag before applying this example.
</details>

<details><summary><strong>9 · Labeled and annotated for cost allocation / ownership tracking</strong></summary>

```hcl
module "priority_class" {
  source = "git::https://github.com/microsoftexpert/terraform-kubernetes-priority-class.git?ref=v1.0.0"

  metadata = {
    name = "risk-analytics-elevated"
    labels = {
      "cost-center" = "cc-1190"
      "team"        = "risk-engineering"
    }
    annotations = {
      "owner-contact" = "risk-eng@financialpartners.com"
    }
  }

  value = 600000
}
```
</details>

<details><summary><strong>10 · Multiple priority tiers via separate module calls</strong></summary>

```hcl
module "priority_high" {
  source = "git::https://github.com/microsoftexpert/terraform-kubernetes-priority-class.git?ref=v1.0.0"

  metadata = { name = "tier-high" }
  value    = 700000
}

module "priority_medium" {
  source = "git::https://github.com/microsoftexpert/terraform-kubernetes-priority-class.git?ref=v1.0.0"

  metadata = { name = "tier-medium" }
  value    = 300000
}

module "priority_low" {
  source = "git::https://github.com/microsoftexpert/terraform-kubernetes-priority-class.git?ref=v1.0.0"

  metadata = { name = "tier-low" }
  value    = 50000
}
```

> ℹ️ This module has no `for_each`-shaped child collection to sweep across tiers in one call (see
> "🧠 Architecture Notes") — a caller wanting several named tiers instantiates this module once per
> tier, exactly as shown, or wraps these calls in their own root-module `for_each` over a map of
> tier name to value.
</details>

<details><summary><strong>11 · Pairing with a PriorityClass-scoped ResourceQuota</strong></summary>

```hcl
module "priority_class" {
  source = "git::https://github.com/microsoftexpert/terraform-kubernetes-priority-class.git?ref=v1.0.0"

  metadata = { name = "high-priority" }
  value    = 800000
}

module "high_priority_quota" {
  source = "git::https://github.com/microsoftexpert/terraform-kubernetes-resource-quota.git?ref=v1.0.0"

  metadata = {
    name      = "high-priority-guardrail"
    namespace = "core-banking-adjacent"
  }

  spec = {
    hard = {
      "pods" = "10"
    }
    scope_selector = {
      match_expressions = {
        PriorityClass = {
          operator = "In"
          values   = [module.priority_class.name]
        }
      }
    }
  }
}
```

> 🔒 Bounding how many Pods may consume a high-priority class with a `scope_selector`-based
> `terraform-kubernetes-resource-quota` limits the blast radius of a misconfigured or over-used
> high-priority workload — see that module's Example 7/8 for the quota-side detail.
</details>

<details><summary><strong>12 · Invalid `value` above the reserved system ceiling — caught at `plan` time</strong></summary>

```hcl
module "priority_class" {
  source = "git::https://github.com/microsoftexpert/terraform-kubernetes-priority-class.git?ref=v1.0.0"

  metadata = { name = "example-invalid-value" }
  value    = 2000000000 # invalid: exceeds the 1-billion caller ceiling
}
```

> ⚠️ This fails `terraform validate`/`plan` immediately with this module's own `error_message` —
> `value` must be `<= 1000000000`. The Kubernetes API server would also reject this value at
> `apply` for a non-`system-`-prefixed PriorityClass, but this module catches it earlier.
</details>

<details><summary><strong>13 · Invalid `preemption_policy` — caught at `plan` time</strong></summary>

```hcl
module "priority_class" {
  source = "git::https://github.com/microsoftexpert/terraform-kubernetes-priority-class.git?ref=v1.0.0"

  metadata          = { name = "example-invalid-policy" }
  value             = 100000
  preemption_policy = "Sometimes" # invalid: not a legal PreemptionPolicy value
}
```

> ⚠️ Fails `terraform validate`/`plan` immediately: `preemption_policy` must be one of
> `"PreemptLowerPriority"` or `"Never"`, enforced by this module's `validation {}` block against the
> Kubernetes core API's own closed enum.
</details>

<details><summary><strong>14 · Caution: `name` prefixed `system-` is rejected only at `apply`, not `plan`</strong></summary>

```hcl
module "priority_class" {
  source = "git::https://github.com/microsoftexpert/terraform-kubernetes-priority-class.git?ref=v1.0.0"

  metadata = { name = "system-my-custom-tier" } # rejected at apply: reserved "system-" prefix
  value    = 100000
}
```

> ⚠️ `terraform validate` and `plan` both succeed — the `system-` prefix reservation is an API-server
> naming convention, not a schema-level or module-level `validation {}` constraint (this module does
> not attempt to replicate every Kubernetes name-format rule in HCL; see `variables.tf`). `apply`
> fails with an API-server rejection. Choose a name without the `system-` prefix.
</details>

<details><summary><strong>15 · 🏗️ End-to-end composition — PriorityClass feeding a Deployment's `priority_class_name`</strong></summary>

```hcl
module "namespace" {
  source = "git::https://github.com/microsoftexpert/terraform-kubernetes-namespace.git?ref=v1.0.0"

  metadata = {
    name = "member-services"
    labels = {
      "pod-security.kubernetes.io/enforce" = "restricted"
    }
  }
}

module "priority_class" {
  source = "git::https://github.com/microsoftexpert/terraform-kubernetes-priority-class.git?ref=v1.0.0"

  metadata = {
    name = "member-services-high"
  }

  value       = 600000
  description = "High priority for member-services request-serving workloads."
}

module "app_deployment" {
  source = "git::https://github.com/microsoftexpert/terraform-kubernetes-deployment.git?ref=v1.0.0"

  metadata = {
    name      = "member-services-api"
    namespace = module.namespace.name
  }

  priority_class_name = module.priority_class.name

  containers = {
    api = {
      image = "registry.internal/member-services-api:1.4.0"
      resources = {
        requests = { cpu = "100m", memory = "128Mi" }
        limits   = { cpu = "500m", memory = "256Mi" }
      }
    }
  }
}
```

> 💡 `module.priority_class.name` feeds `module.app_deployment.priority_class_name` directly —
> confirmed against `terraform-kubernetes-deployment`'s live `variables.tf`
> (`variable "priority_class_name" { type = string; default = null }`, described as referencing "a
> PriorityClass by name only; this module never creates one. The recommended calling pattern feeds
> this from terraform-kubernetes-priority-class's name output."). The same input exists, worded
> identically, on `terraform-kubernetes-stateful-set`, `-daemon-set`, `-job`, and `-cron-job`. As with
> the ResourceQuota/Deployment composition in `terraform-kubernetes-resource-quota`'s README, Terraform's
> implicit graph orders only on the shared `module.namespace.name` reference here — there is no
> Terraform-tracked dependency forcing `module.priority_class` to apply before
> `module.app_deployment`, since `priority_class_name` is a bare string, not a resource reference. If
> `module.app_deployment` applies first and `module.priority_class` does not yet exist, the
> Deployment's Pods are admitted using the cluster's default priority until the PriorityClass is
> created, not rejected outright — see "🔍 Troubleshooting".
</details>

## 📥 Inputs

| Variable | Type | Default | Required |
|---|---|---|---|
| `metadata` | `object({ name = string, labels = optional(map(string), {}), annotations = optional(map(string), {}) })` | — (`name` required) | yes |
| `value` | `number` | — | yes |
| `global_default` | `bool` | `false` | no |
| `description` | `string` | `null` | no |
| `preemption_policy` | `string` | `"PreemptLowerPriority"` | no |

<details><summary>Full <code>object</code> schemas</summary>

```hcl
variable "metadata" {
  type = object({
    name        = string
    labels      = optional(map(string), {})
    annotations = optional(map(string), {})
  })
  nullable = false
}

variable "value" {
  type     = number
  nullable = false

  # 2 validation {} blocks:
  # 1. var.value == floor(var.value) — whole integer only
  # 2. var.value <= 1000000000 — reserved-range ceiling
}

variable "global_default" {
  type     = bool
  default  = false
  nullable = false
}

variable "description" {
  type    = string
  default = null
}

variable "preemption_policy" {
  type     = string
  default  = "PreemptLowerPriority"
  nullable = false

  # 1 validation {} block: contains(["PreemptLowerPriority", "Never"], var.preemption_policy)
}
```

No `namespace` field appears in `metadata` — this resource is cluster-scoped. No `spec` object
wrapper exists — `value`, `global_default`, `description`, and `preemption_policy` are flat,
top-level arguments matching the live schema exactly.
</details>

## 🧾 Outputs

| Output | Description | Sensitive |
|---|---|---|
| `name` | `metadata.name` — **primary_output**; consumed by every workload module's `priority_class_name` input | no |
| `id` | Terraform resource id (the PriorityClass name; no namespace segment) | no |
| `uid` | Kubernetes API server UID | no |
| `value` | the rendered priority integer | no |

No output in this module carries Secret data, so none is marked `sensitive`.

## 🧠 Architecture Notes

- **Cluster-scoped, no `namespace`.** This is the second distinction worth restating beyond the
 Provider/Versions section: `metadata` here has no `namespace` field, full stop — not "optional and
 defaulted," genuinely absent from the schema. A caller migrating a namespaced module's calling
 pattern to this module by habit (passing a `namespace` key) gets a Terraform type error at `plan`
 time, not a silently-ignored field, because this module's `object` type has no such attribute to
 accept it.
- **`global_default` is a cross-instance invariant this library's type system cannot enforce.** Every
 other `validation {}` block in this catalog checks a value against a rule expressible from that one
 resource's own inputs (a closed enum, a numeric range, a mutual-exclusion pair). "At most one
 PriorityClass cluster-wide may set `global_default = true`" is fundamentally different: it is a
 constraint over the set of *all* PriorityClass objects in the cluster, which may span multiple
 Terraform state files, multiple callers, and objects created outside Terraform entirely. No
 `validation {}` block, `data` source, or `check` block scoped to a single module call can see that
 full set reliably at `plan` time. This module documents the constraint loudly (this README, the
 `global_default` variable description, `SCOPE.md`) rather than pretending HCL can close the gap.
- **No `for_each`/child collection.** Confirmed against the live provider schema that this resource's
 schema has zero repeating nested blocks — every argument is a direct scalar. There is no
 container/volume/env-style "natural map key" pattern to apply here, unlike the composite workload
 modules.
- **`value` is functionally immutable for already-scheduled Pods.** Changing `value` and re-`apply`ing
 is an in-place update to the PriorityClass object itself (not force-new), but Kubernetes does not
 retroactively walk existing Pods and re-evaluate their effective priority — only Pods scheduled
 *after* the change see the new value for that class name.
- **`priority_class_name` on a consuming module is a bare string, not a Terraform resource
 reference.** Every workload module in this catalog that exposes `priority_class_name` types it as
 `optional(string)`, feeding from this module's `name` output by *value*, not by Terraform's
 resource-graph dependency mechanism. Destroying this module's PriorityClass while a workload module
 still references its old name by string produces no Terraform-visible error on either side — the
 failure surfaces only as a Pod admission behavior change on the consuming module's next `apply` or
 Pod restart.
- `terraform destroy` on this module only removes the one `kubernetes_priority_class_v1` object; it
 never cascades to any Pod, Deployment, or other workload referencing it by name (unlike destroying
 a Namespace, which cascades to everything inside it).

## 🧱 Design Principles

This module has no directly-matching row in this suite's secure-defaults convention — scheduling priority
is an operational/availability concern (which workload wins scheduling contention or gets preempted
under pressure) rather than a security-posture toggle like `run_as_non_root` or
`automount_service_account_token`. Stating that explicitly here rather than forcing an ill-fitting
row: the closest this suite's convention ever comes to this module's concern is the "Resource requests/limits" row
(unbounded workloads as a cluster-stability risk), which this module complements at a different
layer — requests/limits bound *how much* a Pod can consume; PriorityClass governs *who wins* when
aggregate demand exceeds what's available. Pairing a high-value PriorityClass with a
`scope_selector`-based `terraform-kubernetes-resource-quota` (Example 11) is this catalog's recommended
mitigation for the closest analogous risk — an untrusted or careless caller assigning high priority
broadly enough to starve everything else.

## 🚀 Runbook

```bash
terraform init -backend=false
terraform validate
terraform fmt -check
```

Pin `?ref=v1.0.0` in every `source =` line — never a branch. This library is plan-only: a human
applies from CI after review, and no step in authoring this module ever runs `terraform apply`.

## 🧪 Testing

`terraform validate` and `terraform fmt -check` prove HCL syntax, required-field presence,
`object` type conformance, and this module's three `validation {}` blocks offline — for example,
that `value` is a whole integer no greater than 1,000,000,000 and that `preemption_policy` is one of
the two legal enum members. They cannot catch: whether the Terraform execution identity's RBAC
actually permits `create` on `priorityclasses` cluster-wide (apply time only, see "🔑 Required RBAC
Permissions"), whether a second PriorityClass elsewhere in the cluster already carries
`global_default = true` (apply/admission time only, and even then may silently degrade rather than
hard-fail — see "🧠 Architecture Notes"), whether a `metadata.name` prefixed `system-` will be
rejected (apply time only — see Example 14), or whether a consuming workload module's
`priority_class_name` string still points at a name this module actually created (never checked by
Terraform on either module — a plain string match evaluated by the Kubernetes API server at that
workload's own `apply`).

## 💬 Example Output

```
$ terraform output
id = "member-services-high"
name = "member-services-high"
uid = "3f8a1c9e-6d2b-4e7a-9c1f-8a2b4c6d8e0f"
value = 600000
```

## 🔍 Troubleshooting

| Symptom | Cause | Fix |
|---|---|---|
| Namespace stuck in `Terminating`, and Pods that reference a `priority_class_name` created by this module never actually get cleaned up either | A resource inside that namespace has a finalizer that never resolves (common with certain admission webhooks or CRD-backed resources) — this module itself is cluster-scoped and not namespace-bound, but Pods in the stuck namespace can still reference a PriorityClass this module created | Identify the stuck resource (`kubectl get namespace <ns> -o json` under `status.conditions`); as a last resort, `kubectl patch namespace <ns> -p '{"spec":{"finalizers":[]}}' --type=merge` — this can orphan resources the finalizer was protecting, so treat it as a recovery step, not routine practice. This module's own PriorityClass object is unaffected either way, since it lives outside the namespace |
| `terraform apply` fails with `PriorityClass "<name>" is invalid: <field>: Forbidden: field is immutable` or a rejection naming `metadata.name` | `metadata.name` was changed after creation — force-new, no in-place rename in the underlying Kubernetes API. `value` itself is mutable in-place (not force-new), but is functionally immutable for Pods already scheduled under the old value — see "🧠 Architecture Notes" | Confirm this is intentional (destroy + create of the PriorityClass object, and every workload's string reference must still resolve to a name that exists); if unintentional, revert. `terraform plan` correctly previews the `metadata.name` case as a replace |
| `terraform apply` for THIS module succeeds cleanly, but a **separate** Deployment/Job/StatefulSet module's `apply` in the same cluster is rejected, or a second `global_default = true` PriorityClass silently stops being the effective default | Cross-object, cluster-wide invariants this module cannot see: (a) a workload's `priority_class_name` points at a name that does not exist or was deleted — Terraform has no dependency link between the two modules; (b) more than one PriorityClass cluster-wide now carries `global_default = true`, and the API server has fallen back to the smallest such value | For (a): confirm the consuming module's `priority_class_name` matches an existing, currently-applied PriorityClass `name` output exactly. For (b): maintain a manual, cluster-wide inventory of which single PriorityClass owns `global_default = true`; neither failure mode is visible to `terraform plan` on either module — see "🧠 Architecture Notes" and `SCOPE.md` |
| `terraform apply` fails with an API-server rejection naming `metadata.name`, even though `terraform validate`/`plan` succeeded cleanly | The chosen `name` is prefixed `system-`, reserved for the two built-in PriorityClasses (`system-cluster-critical`, `system-node-critical`) — an API-server naming convention this module does not replicate as a `validation {}` block (see Example 14) | Rename to something not prefixed `system-` and re-`apply` |
| A workload's Pods show unexpected `spec.replicas` drift that seems unrelated to anything this module changed | Not applicable to this module directly — this module is not itself replica-bearing and creates no Pod template. If a Deployment's `spec.replicas` is drifting, the cause is an HPA (`terraform-kubernetes-horizontal-pod-autoscaler`) rewriting it outside Terraform's control, per this suite's provider-wide schema notes — unrelated to which PriorityClass that Deployment references | Documented here for completeness per this suite's README convention, which requires this row in every module regardless of resource type; see the Deployment/HPA modules' own Troubleshooting tables for the actual mitigation (`lifecycle { ignore_changes = [spec[0].replicas] }`) |
| `terraform apply` for this module hangs unexpectedly | Provider `exec` auth plugin's short-lived token expired mid-`apply` (e.g. `az aks get-token`, `aws eks get-token`) | Re-authenticate at the caller's root module and re-run; this module has no auth configuration of its own to fix |

## 🔗 Related Docs

- [`kubernetes_priority_class_v1` provider docs](https://registry.terraform.io/providers/hashicorp/kubernetes/latest/docs/resources/priority_class_v1)
- [Kubernetes: Pod Priority and Preemption](https://kubernetes.io/docs/concepts/scheduling-eviction/pod-priority-preemption/)
- `SCOPE.md` (this module) — RBAC permissions, prerequisites, consumes/emits, provider gotchas
- `terraform-kubernetes-deployment`, `-stateful-set`, `-daemon-set`, `-job`, `-cron-job` — consume this module's `name` output as `priority_class_name`
- `terraform-kubernetes-resource-quota` — pair via `scope_selector.match_expressions.PriorityClass` to bound consumption of a given priority tier
