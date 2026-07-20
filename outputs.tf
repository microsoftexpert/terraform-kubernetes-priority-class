output "id" {
 description = "Terraform-assigned resource id for this PriorityClass (its name — PriorityClass is a non-namespaced object, so the id carries no namespace segment). primary_output."
 value = kubernetes_priority_class_v1.this.id
}

output "uid" {
 description = "Kubernetes API server UID for this PriorityClass. Survives a Terraform-side replace, unlike `id`; useful for cross-referencing with kubectl or audit logs."
 value = kubernetes_priority_class_v1.this.metadata[0].uid
}

output "name" {
 description = "metadata.name of this PriorityClass. This is the value every Pod-spec-bearing workload module in this catalog (terraform-kubernetes-deployment, -stateful-set, -daemon-set, -job, -cron-job) consumes as its own `priority_class_name` input."
 value = kubernetes_priority_class_v1.this.metadata[0].name
}

output "value" {
 description = "The rendered priority integer (spec value) for this PriorityClass — useful for a consuming workload module or reviewer to confirm/log which numeric priority a given priority_class_name maps to without a second lookup against the cluster."
 value = kubernetes_priority_class_v1.this.value
}

# No `namespace` output — this resource has none, since PriorityClass is cluster-scoped.
# No output here carries Secret data, so none is marked `sensitive = true`.
