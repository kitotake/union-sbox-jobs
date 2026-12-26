-- Demandes faites par un joueur. `actor` doit être le Player fourni par le serveur
-- (expéditeur d'une commande), jamais une valeur envoyée par le client.
local Jobs = UnionFramework.Jobs
local lastChange = {} -- SteamID -> CurTime()

Jobs.CONSOLE = {} -- console serveur : tous les droits

local function isPlayer(ply)
	return ply ~= nil and ply ~= Jobs.CONSOLE and IsValid(ply)
end

local function isAdmin(actor, target)
	if actor == Jobs.CONSOLE then return true end
	if not Jobs.CheckPermission(actor, "union_jobs.manage") then return false end
	if actor ~= target then
		if not permissions or type(permissions.CanTarget) ~= "function" then return false end
		local ok, allowed = pcall(permissions.CanTarget, actor, target)
		return ok and allowed == true
	end
	return true
end

-- Un responsable gère uniquement les grades inférieurs au sien, dans son métier.
local function managerLevel(actor, target)
	if not isPlayer(actor) or actor:SteamID() == target:SteamID() then return nil end
	local mine, theirs = Jobs.GetPlayerJob(actor), Jobs.GetPlayerJob(target)
	if mine and theirs and mine.canManage and mine.jobId == theirs.jobId and theirs.level < mine.level then
		return mine.level
	end
	return nil
end

local function selfService(ply, action)
	if not isPlayer(ply) then return false, "invalid_player" end
	local key = ply:SteamID()
	if lastChange[key] and CurTime() - lastChange[key] < Jobs.Config.changeCooldown then
		return false, "cooldown"
	end
	local ok, code = action()
	if ok and code ~= "unchanged" then lastChange[key] = CurTime() end
	return ok, code
end

function Jobs.PlayerJoin(ply, jobId)
	return selfService(ply, function() return Jobs.Assign(ply, jobId) end)
end

-- Quitter son métier ramène au métier par défaut.
local function release(target)
	local default = Jobs.Config.defaultJob
	local current = Jobs.GetPlayerJob(target)
	if not current then return false, "no_job" end
	if current.jobId == default then return true, "unchanged" end
	if default then return Jobs.Assign(target, default) end
	return Jobs.Unassign(target)
end

function Jobs.PlayerQuit(ply)
	return selfService(ply, function() return release(ply) end)
end

function Jobs.AdminAssign(actor, target, jobId)
	if not isPlayer(target) then return false, "invalid_player" end
	if not isAdmin(actor, target) then return false, "not_allowed" end
	return Jobs.Assign(target, jobId, { appointed = true })
end

function Jobs.AdminRevoke(actor, target)
	if not isPlayer(target) then return false, "invalid_player" end
	if not isAdmin(actor, target) and not managerLevel(actor, target) then return false, "not_allowed" end
	return release(target)
end

local function changeGrade(actor, target, pick)
	if not isPlayer(target) then return false, "invalid_player" end
	local admin = isAdmin(actor, target)
	local limit = not admin and managerLevel(actor, target)
	if not admin and not limit then return false, "not_allowed" end

	local current = Jobs.GetPlayerJob(target)
	if not current then return false, "no_job" end
	local grades = Jobs.Get(current.jobId).grades
	local grade, err = pick(grades, current)
	if not grade then return false, err end
	if limit and grade.level >= limit then return false, "not_allowed" end
	return Jobs.SetGrade(target, grade.id)
end

function Jobs.AdminSetGrade(actor, target, gradeId)
	return changeGrade(actor, target, function(grades)
		for _, grade in ipairs(grades) do
			if grade.id == gradeId then return grade end
		end
		return nil, "unknown_grade"
	end)
end

function Jobs.AdminPromote(actor, target)
	return changeGrade(actor, target, function(grades, current)
		return grades[current.level + 1], "max_grade"
	end)
end

function Jobs.AdminDemote(actor, target)
	return changeGrade(actor, target, function(grades, current)
		return grades[current.level - 1], "min_grade"
	end)
end
