# SCHEMA FINDING — confirmed against the live hashicorp/kubernetes ~> 3.2 (3.2.1) schema for
# kubernetes_priority_class_v1, cross-checked against the resource documentation:
# - Required: `metadata` (Block List, Min:1, Max:1), `value` (Number).
# - Optional: `description` (String), `global_default` (Boolean), `preemption_policy` (String,
# "Defaults to PreemptLowerPriority if unset").
# - Read-only: `id`.
# - `metadata` nested schema exposes only `name`, `labels`, `annotations`, `generate_name`
# (Optional) and `generation`/`resource_version`/`uid` (Read-Only) — there is NO `namespace`
# field anywhere in this resource's metadata block. kubernetes_priority_class_v1 is confirmed
# cluster-scoped (the schema's own docstring states "A PriorityClass is a non-namespaced
# object..."). This module's `metadata` object variable below deliberately omits `namespace`,
# unlike every namespaced-resource module in this catalog.
# - `value`, `description`, `global_default`, and `preemption_policy` are all flat, top-level
# scalar resource arguments in the live schema — there is no nested `spec` block on this
# resource, so this module models them as flat top-level variables (mirroring
# terraform-kubernetes-config-map's `data`/`binary_data`/`immutable` pattern) rather than
# synthesizing a `spec` object that the actual API object does not have.
# - No repeating/`for_each`-shaped nested block exists anywhere in this resource's schema —
# confirmed no child collection variable is needed here.
# - No `timeouts` block is defined anywhere in this resource's schema (confirmed against the live
# provider schema — unlike kubernetes_namespace_v1's delete-only timeouts or
# kubernetes_resource_quota_v1's create/update-only timeouts) — per this suite's convention, no
# `timeouts` variable is modeled here since the provider schema genuinely has none for this
# resource, not merely because the library avoids assuming one.
# - No Secret-bearing field exists anywhere in this resource's schema — nothing here carries
# `sensitive = true`.
# - `metadata.generate_name` exists in the live schema but, consistent with every sibling module in
# this catalog (see terraform-kubernetes-service-account's identical decision), this module does not
# expose it: every module here requires a caller-supplied, deterministic `name` so Terraform's
# own identity model stays predictable.
# - This module is not Pod-spec-bearing (it defines a priority value that a Pod spec elsewhere
# references by name; it renders no Pod template of its own) and creates no ServiceAccount — the
# `resources.requests`/`limits` and `automount_service_account_token` secure-defaults rows do not
# apply and are deliberately not modeled as variables here.
# - No `tags` variable and no universal `timeouts` tail — this provider has neither (per this
# suite's convention); Kubernetes' equivalent of tagging (`metadata.labels`/`annotations`) is already
# first-class in `var.metadata` below.

variable "metadata" {
 description = <<-EOT
 Standard Kubernetes ObjectMeta for this PriorityClass. Shape:

 metadata = {
 name = string # required; force-new
 labels = optional(map(string), {})
 annotations = optional(map(string), {})
 }

 Kubernetes-specific notes (confirmed against the live provider schema):
 - PriorityClass is CLUSTER-SCOPED; there is no `metadata.namespace` field on this resource,
 unlike every namespaced module in this library. Do not add one here.
 - `name` is documented as "must be unique. Cannot be updated." — force-new, no in-place rename.
 Renaming a PriorityClass is always destroy + create; any Pod spec still referencing the old
 `priority_class_name` by string will fail to find it once the old object is gone (Kubernetes
 does not track that reference as a Terraform-visible dependency — see this module's README
 "Troubleshooting" table).
 - `name` must not be prefixed with `system-` — that prefix is reserved by the Kubernetes API for
 the two built-in PriorityClasses (`system-cluster-critical`, `system-node-critical`). This is a
 naming-convention constraint enforced by the API server, not the Terraform schema, so a
 caller-chosen name starting with `system-` will `plan` clean and fail only at `apply`.
 - `labels` and `annotations` default to an empty map — this module does not invent a
 Kubernetes-side default, since the API itself applies none on its own when they are unset.
 EOT

 type = object({
 name = string
 labels = optional(map(string), {})
 annotations = optional(map(string), {})
 })

 nullable = false
}

variable "value" {
 description = <<-EOT
 The integer priority value pods receive when they carry this PriorityClass's `name` in their Pod
 spec's `priority_class_name` field. Required by the live schema — this is the entire purpose of
 the resource, so there is no sensible library-wide default and this module does not supply one.
 Higher values mean higher scheduling priority; the Kubernetes scheduler uses this value to decide
 which pending Pods get scheduled first and which lower-priority, already-running Pods may be
 preempted to make room.

 Kubernetes-specific notes (per the upstream scheduling/priority-preemption concept docs, verified
 via web-fetched official Kubernetes documentation on 2026-07-06):
 - Legal range for a caller-defined PriorityClass is any 32-bit integer value less than or equal
 to 1,000,000,000 (one billion). Values above 1 billion are reserved by upstream Kubernetes for
 the two built-in, system-critical PriorityClasses (`system-cluster-critical`,
 `system-node-critical`) and are rejected by the API server for any ordinary, caller-created
 PriorityClass at `apply` time — Terraform's type system cannot see this reserved-range rule on
 its own (the live schema types `value` as a plain `Number` with no upper-bound enum), so this
 module enforces the upper bound with its own `validation {}` block per this suite's convention.
 - In a cluster where not all callers/users are trusted, a caller able to set very high priority
 values can starve or evict lower-priority workloads cluster-wide; pair high-value PriorityClass
 usage with a `scope_selector`-based `terraform-kubernetes-resource-quota` (`PriorityClass` scope)
 to bound how many Pods may actually consume a given high-priority class.
 - This value is effectively immutable in practice for already-scheduled Pods: changing `value`
 here and re-`apply`-ing updates the PriorityClass object in place, but it does NOT
 retroactively re-prioritize or re-schedule Pods that were already admitted under the old value
 — only newly scheduled Pods referencing this PriorityClass by name see the new value. See this
 module's README "Troubleshooting" table.
 EOT

 type = number

 nullable = false

 validation {
 condition = var.value == floor(var.value)
 error_message = "value must be a whole integer — the Kubernetes API's PriorityClass.value field has no fractional component."
 }

 validation {
 condition = var.value <= 1000000000
 error_message = "value must be <= 1000000000 (1 billion). Values above 1 billion are reserved by upstream Kubernetes for the built-in system-critical PriorityClasses (system-cluster-critical, system-node-critical) and are rejected by the API server for a caller-created PriorityClass."
 }
}

variable "global_default" {
 description = <<-EOT
 Whether this PriorityClass should be used as the cluster's default priority for any Pod that does
 not explicitly set `priority_class_name`. Optional; defaults to `false`, matching the Kubernetes
 API's own documented default (unset behaves as `false`) — this is not a secure-by-default
 inversion, it is a direct restatement of the upstream default per this suite's convention.

 ⚠️ CLUSTER-WIDE UNIQUENESS CONSTRAINT — READ BEFORE SETTING `true`: at most one PriorityClass in
 the ENTIRE CLUSTER is meant to carry `global_default = true`. This is a cross-object invariant
 the Kubernetes API server enforces at admission time, not a per-resource field constraint —
 Terraform's type system, and this module in isolation, CANNOT see or validate it, because
 Terraform has no visibility into PriorityClass objects created by other module instances, other
 Terraform state files, or `kubectl` outside this module entirely. If a second PriorityClass with
 `global_default = true` already exists cluster-wide, THIS module's own `plan` and `validate` will
 still succeed cleanly — the conflict surfaces only at THIS resource's own `apply`, as an API
 server rejection. (The upstream docs additionally note that if more than one PriorityClass
 somehow ends up with `global_default = true`, the API falls back to using the smallest such
 value as the effective default — a degraded-but-defined fallback, not a hard failure, which makes
 this misconfiguration easy to miss in practice.) This is documented as a deliberate design
 limitation in this module's SCOPE.md "Design decisions" section, not a gap to be fixed in HCL —
 there is no Terraform-only mechanism to express a constraint that spans independent module calls
 and independent state files.
 EOT

 type = bool
 default = false

 nullable = false
}

variable "description" {
 description = <<-EOT
 An arbitrary, human-readable string usually stating guidelines on when this PriorityClass should
 be used (surfaced verbatim by `kubectl describe priorityclass`). Optional; the Kubernetes API
 applies no default of its own when this is unset, so this module defaults it to `null` rather
 than inventing a non-empty placeholder string.
 EOT

 type = string
 default = null
}

variable "preemption_policy" {
 description = <<-EOT
 PreemptionPolicy is the policy for preempting (evicting) lower-priority pods to make scheduling
 room for a Pod carrying this PriorityClass. Legal values, confirmed against the live schema and
 the upstream Kubernetes API's own closed `PreemptionPolicy` enum:

 - "PreemptLowerPriority" — this PriorityClass's Pods may preempt lower-priority Pods (the
 upstream Kubernetes API's own documented default when the field is left unset).
 - "Never" — this PriorityClass's Pods wait in the scheduling queue ahead of
 lower-priority Pods rather than preempting any already-running Pod. Useful for workloads
 that should queue politely for capacity rather than force out running work.

 This module bakes in `optional(string, "PreemptLowerPriority")` per this suite's convention — an
 explicit restatement of the upstream default, not an override of it. The live schema types this
 field as a plain `String` with no schema-level enum, so this module enforces the two-value closed
 set with its own `validation {}` block per this suite's convention.
 EOT

 type = string
 default = "PreemptLowerPriority"

 nullable = false

 validation {
 condition = contains(["PreemptLowerPriority", "Never"], var.preemption_policy)
 error_message = "preemption_policy must be one of: \"PreemptLowerPriority\", \"Never\"."
 }
}
