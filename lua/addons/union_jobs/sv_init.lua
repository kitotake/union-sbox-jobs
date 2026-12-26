-- Ordre explicite : tout est défini avant Initialize.
include("sv_config.lua")
include("sv_service.lua")
include("sv_actions.lua")
include("sv_commands.lua")
include("sv_selftest.lua")
local STARTER_JOBS = include("sv_definitions.lua")

UnionFramework.Modules.Initialize("union_jobs", "server", function()
	for _, definition in ipairs(STARTER_JOBS) do
		local ok, err = UnionFramework.Jobs.Register(definition)
		if not ok and err ~= "duplicate_job" then
			UnionFramework.Log.Info("jobs", "job '" .. definition.id .. "' rejected: " .. err)
		end
	end
	UnionFramework.Services.Register("union_jobs", "jobs", UnionFramework.Jobs)
	UnionFramework.Log.Info("jobs", "server ready, authority: " .. UnionFramework.Jobs.Config.authority)
end)
