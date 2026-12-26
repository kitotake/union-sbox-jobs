-- Commandes : rp ujob <sous-commande>. Le joueur est celui fourni par le runtime.
local Jobs = UnionFramework.Jobs

local USAGE = "rp ujob list | info | join <métier> | quit | set <joueur> <métier> | grade <joueur> <grade>"
	.. " | promote <joueur> | demote <joueur> | revoke <joueur> | selftest"

-- SteamID exact, sinon fragment de nom désignant un seul joueur.
local function findPlayer(text)
	if type(text) ~= "string" or text == "" then return nil end
	local matches = {}
	for _, ply in ipairs(player.GetAll()) do
		if ply:SteamID() == text then return ply end
		if ply:Nick():lower():find(text:lower(), 1, true) then matches[#matches + 1] = ply end
	end
	if #matches == 1 then return matches[1] end
	return nil
end

concommand.Add("ujob", function(ply, _, args)
	local actor = ply == nil and Jobs.CONSOLE or ply
	local function reply(text)
		if ply == nil then print(text) else ply:ChatPrint(text) end
	end
	local function report(_, code)
		reply(Jobs.GetErrorMessage(code))
	end

	local sub = args[1]
	if sub == "list" then
		for _, job in ipairs(Jobs.GetAll()) do
			reply(job.id .. " : " .. job.name .. " (" .. job.members .. "/" .. (job.maxPlayers or "illimité") .. ")")
		end
	elseif sub == "info" then
		local current = ply and Jobs.GetPlayerJob(ply)
		reply(current and (current.jobName .. ", " .. current.gradeName) or "Aucun métier.")
	elseif sub == "join" then
		report(Jobs.PlayerJoin(ply, args[2]))
	elseif sub == "quit" then
		report(Jobs.PlayerQuit(ply))
	elseif sub == "set" then
		report(Jobs.AdminAssign(actor, findPlayer(args[2]), args[3]))
	elseif sub == "grade" then
		report(Jobs.AdminSetGrade(actor, findPlayer(args[2]), args[3]))
	elseif sub == "promote" then
		report(Jobs.AdminPromote(actor, findPlayer(args[2])))
	elseif sub == "demote" then
		report(Jobs.AdminDemote(actor, findPlayer(args[2])))
	elseif sub == "revoke" then
		report(Jobs.AdminRevoke(actor, findPlayer(args[2])))
	elseif sub == "selftest" then
		if actor ~= Jobs.CONSOLE and not Jobs.CheckPermission(ply, "union_jobs.manage") then
			reply(Jobs.GetErrorMessage("not_allowed"))
		else
			Jobs.RunSelfTest(reply)
		end
	else
		reply(USAGE)
	end
end, nil, "Métiers Union-RP")
