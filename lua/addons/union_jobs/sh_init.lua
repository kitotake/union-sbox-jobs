UnionFramework.Modules.Register("union_jobs", {
	version = "0.2.0",
	apiVersion = UnionFramework.API_VERSION,
	dependencies = { "union_framework" },
})

UnionFramework.Jobs = UnionFramework.Jobs or {}

-- Permissions du module "permissions" du gamemode base (absent : tout accès protégé est refusé).
if permissions and permissions.Register then
	permissions.Register("union_jobs.manage", {
		default = "admin", category = "Union Jobs", description = "Gérer le métier et le grade des joueurs",
	})
	permissions.Register("union_jobs.join.police", {
		default = "admin", category = "Union Jobs", description = "Rejoindre la police",
	})
end

UnionFramework.Modules.Initialize("union_jobs", "shared", function()
	UnionFramework.Log.Info("jobs", "shared definitions ready")
end)
