# kubernetes_priority_class_v1.this is the sole keystone resource for this standalone module.
# No child for_each collections exist here by design — confirmed against the live provider schema that this
# resource's schema has no repeating/nested block; every argument is a flat scalar. All fields below
# are direct scalar assignments (no `dynamic` blocks are needed), and try(x, null) is not used because
# every var.* referenced here already carries its own type-level default or is genuinely required.
#
# No cross-module resource references: this module has no upstream dependency on any sibling module's
# output — it is typically among the earliest-created cluster-admin primitives, alongside
# terraform-kubernetes-namespace. It is instead a natural early dependency FOR later Pod-spec-bearing
# workload modules (terraform-kubernetes-deployment, -stateful-set, -daemon-set, -job, -cron-job), which
# consume this module's `name` output as their own `priority_class_name` input.
resource "kubernetes_priority_class_v1" "this" {
 metadata {
 name = var.metadata.name
 labels = var.metadata.labels
 annotations = var.metadata.annotations
 }

 value = var.value
 description = var.description
 global_default = var.global_default
 preemption_policy = var.preemption_policy
}
