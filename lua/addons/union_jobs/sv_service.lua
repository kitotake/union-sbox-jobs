-- Registre et affectations. API de confiance : à appeler uniquement depuis du code serveur.
-- Pour une demande venant d'un joueur, utiliser sv_actions.lua.
local Jobs = UnionFramework.Jobs

local definitions = {}
local order = {}
local records = {} -- SteamID -> { jobId, grade (index), appointed, leftAt }
local permissionChecker = nil

local MESSAGES = {
	assigned = "Métier attribué.", unchanged = "Aucun changement.", unassigned = "Métier retiré.",
	grade_changed = "Grade modifié.", invalid_player = "Joueur invalide.", unknown_job = "Métier inconnu.",
	unknown_grade = "Grade inconnu.", access_denied = "Accès refusé à ce métier.", job_full = "Métier complet.",
	no_job = "Ce joueur n’a pas de métier.", max_grade = "Déjà au grade le plus élevé.",
	min_grade = "Déjà au grade le plus bas.", not_allowed = "Permission insuffisante.",
	cooldown = "Patientez avant de changer de métier.", module_inactive = "Module inactif : DarkRP fait autorité.",
}

function Jobs.GetErrorMessage(code)
	return MESSAGES[code] or tostring(code)
end

local function isText(value)
	return type(value) == "string" and value ~= ""
end

local function isId(value)
	return isText(value) and value:match("^[a-z0-9_]+$") ~= nil
end

local function isInteger(value, minimum)
	return type(value) == "number" and value >= minimum and value % 1 == 0
end

local function isActive()
	return Jobs.Config.authority == "union_jobs"
end

-- L'identité est toujours lue sur l'objet Player du serveur.
local function playerKey(ply)
	if not ply or not IsValid(ply) then return nil end
	local steamId = ply:SteamID()
	if not isText(steamId) or steamId == "0" then return nil end
	return steamId
end

-- Oublie les joueurs partis depuis plus longtemps que le délai de reconnexion.
local function purge()
	for key, record in pairs(records) do
		if record.leftAt and CurTime() - record.leftAt >= Jobs.Config.reconnectGrace then
			records[key] = nil
		end
	end
end

local function countMembers(jobId)
	purge()
	local count = 0
	for _, record in pairs(records) do
		if record.jobId == jobId then count = count + 1 end
	end
	return count
end

local function copyList(list)
	local copy = {}
	for i, value in ipairs(list or {}) do copy[i] = value end
	return copy
end

local function buildDefinition(def)
	if type(def) ~= "table" or not isId(def.id) or not isText(def.name) then return nil, "invalid_definition" end
	if def.description ~= nil and type(def.description) ~= "string" then return nil, "invalid_definition" end
	if def.maxPlayers ~= nil and not isInteger(def.maxPlayers, 1) then return nil, "invalid_slots" end
	if type(def.grades) ~= "table" or #def.grades == 0 then return nil, "invalid_grades" end

	local grades, seen = {}, {}
	for i, grade in ipairs(def.grades) do
		if type(grade) ~= "table" or not isId(grade.id) or seen[grade.id]
			or not isText(grade.name) or not isInteger(grade.salary, 0)
			or (grade.permissions ~= nil and type(grade.permissions) ~= "table") then
			return nil, "invalid_grades"
		end
		for _, permission in ipairs(grade.permissions or {}) do
			if not isText(permission) then return nil, "invalid_grades" end
		end
		seen[grade.id] = true
		grades[i] = {
			id = grade.id, name = grade.name, salary = grade.salary,
			canManage = grade.canManage == true, permissions = copyList(grade.permissions),
		}
	end

	local access = def.access or {}
	if type(access) ~= "table" or (access.permission ~= nil and not isText(access.permission))
		or (access.conditions ~= nil and type(access.conditions) ~= "table") then
		return nil, "invalid_access"
	end
	local conditions = {}
	for i, condition in ipairs(access.conditions or {}) do
		if type(condition) ~= "table" or not isId(condition.id) or not isText(condition.description)
			or type(condition.check) ~= "function" then
			return nil, "invalid_access"
		end
		conditions[i] = { id = condition.id, description = condition.description, check = condition.check }
	end

	return {
		id = def.id, name = def.name, description = def.description or "", maxPlayers = def.maxPlayers,
		grades = grades, permission = access.permission, conditions = conditions,
	}
end

local function publicView(def)
	local grades, conditions = {}, {}
	for i, g in ipairs(def.grades) do
		grades[i] = {
			id = g.id, name = g.name, salary = g.salary, level = i,
			canManage = g.canManage, permissions = copyList(g.permissions),
		}
	end
	for i, c in ipairs(def.conditions) do
		conditions[i] = { id = c.id, description = c.description }
	end
	return {
		id = def.id, name = def.name, description = def.description, maxPlayers = def.maxPlayers,
		members = countMembers(def.id), grades = grades,
		access = { permission = def.permission, conditions = conditions },
	}
end

function Jobs.Register(def)
	local built, err = buildDefinition(def)
	if not built then return false, err end
	if definitions[built.id] then return false, "duplicate_job" end
	definitions[built.id] = built
	order[#order + 1] = built.id
	return true, "registered"
end

function Jobs.Unregister(jobId)
	if not definitions[jobId or ""] then return false, "unknown_job" end
	if countMembers(jobId) > 0 then return false, "job_in_use" end
	definitions[jobId] = nil
	for i, id in ipairs(order) do
		if id == jobId then table.remove(order, i) break end
	end
	return true, "unregistered"
end

function Jobs.Get(jobId)
	local def = definitions[jobId or ""]
	return def and publicView(def) or nil
end

function Jobs.GetAll()
	local list = {}
	for i, jobId in ipairs(order) do list[i] = publicView(definitions[jobId]) end
	return list
end

-- Remplace le vérificateur du runtime (ex. permissions du Union Framework). nil pour revenir au défaut.
function Jobs.SetPermissionChecker(checker)
	if checker ~= nil and type(checker) ~= "function" then return false end
	permissionChecker = checker
	return true
end

-- Refus par défaut : ni vérificateur, ni HasPermission, ou erreur = accès fermé.
function Jobs.CheckPermission(ply, permission)
	if not playerKey(ply) then return false end
	local ok, allowed = pcall(function()
		if permissionChecker then return permissionChecker(ply, permission) end
		if ply.HasPermission then return ply:HasPermission(permission) end
		return false
	end)
	return ok and allowed == true
end

local function hasAccess(ply, def)
	if def.permission and not Jobs.CheckPermission(ply, def.permission) then return false end
	for _, condition in ipairs(def.conditions) do
		local ok, allowed = pcall(condition.check, ply)
		if not ok or allowed ~= true then return false end
	end
	return true
end

local function describe(record)
	if not record then return nil end
	local def = definitions[record.jobId]
	local grade = def.grades[record.grade]
	return {
		jobId = def.id, jobName = def.name, gradeId = grade.id, gradeName = grade.name,
		level = record.grade, salary = grade.salary, canManage = grade.canManage,
	}
end

-- Publie l'état (NW vars écrites par le serveur seul) et prévient les autres modules.
local function publish(ply, previous)
	local current = describe(records[ply:SteamID()])
	ply:SetNWString("union_jobs.job", current and current.jobId or "")
	ply:SetNWString("union_jobs.grade", current and current.gradeId or "")
	hook.Run("UnionJobChanged", ply, previous, current)
end

-- options.appointed : nomination par un responsable, les conditions d'accès sont ignorées.
function Jobs.Assign(ply, jobId, options)
	if not isActive() then return false, "module_inactive" end
	local key = playerKey(ply)
	if not key then return false, "invalid_player" end
	local def = definitions[jobId or ""]
	if not def then return false, "unknown_job" end

	purge()
	local record = records[key]
	if record and not record.leftAt and record.jobId == def.id then return true, "unchanged" end

	local appointed = options ~= nil and options.appointed == true
	if not appointed and not hasAccess(ply, def) then return false, "access_denied" end

	record = records[key] -- relu après les conditions, qui sont du code externe
	local holdsSlot = record ~= nil and record.jobId == def.id
	if def.maxPlayers and not holdsSlot and countMembers(def.id) >= def.maxPlayers then
		return false, "job_full"
	end

	local previous = describe(record)
	records[key] = { jobId = def.id, grade = 1, appointed = appointed }
	publish(ply, previous)
	return true, "assigned"
end

function Jobs.Unassign(ply)
	if not isActive() then return false, "module_inactive" end
	local key = playerKey(ply)
	if not key then return false, "invalid_player" end
	if not records[key] then return false, "no_job" end
	local previous = describe(records[key])
	records[key] = nil
	publish(ply, previous)
	return true, "unassigned"
end

function Jobs.SetGrade(ply, gradeId)
	if not isActive() then return false, "module_inactive" end
	local key = playerKey(ply)
	if not key then return false, "invalid_player" end
	local record = records[key]
	if not record or record.leftAt then return false, "no_job" end
	for i, grade in ipairs(definitions[record.jobId].grades) do
		if grade.id == gradeId then
			if record.grade == i then return true, "unchanged" end
			local previous = describe(record)
			record.grade = i
			publish(ply, previous)
			return true, "grade_changed"
		end
	end
	return false, "unknown_grade"
end

local function step(ply, direction, limitCode)
	local current = Jobs.GetPlayerJob(ply)
	if not current then return false, playerKey(ply) and "no_job" or "invalid_player" end
	local grade = definitions[current.jobId].grades[current.level + direction]
	if not grade then return false, limitCode end
	return Jobs.SetGrade(ply, grade.id)
end

function Jobs.Promote(ply) return step(ply, 1, "max_grade") end
function Jobs.Demote(ply) return step(ply, -1, "min_grade") end

function Jobs.GetPlayerJob(ply)
	local key = playerKey(ply)
	local record = key and records[key]
	if not record or record.leftAt then return nil end
	return describe(record)
end

-- Joueurs connectés exerçant un métier.
function Jobs.GetMembers(jobId)
	local members = {}
	for _, ply in ipairs(player.GetAll()) do
		local current = Jobs.GetPlayerJob(ply)
		if current and current.jobId == jobId then members[#members + 1] = ply end
	end
	return members
end

-- Permission métier (ex. "police.arrest") : celles du grade actuel et des grades inférieurs.
function Jobs.HasPermission(ply, permission)
	local current = Jobs.GetPlayerJob(ply)
	if not current or not isActive() then return false end
	local grades = definitions[current.jobId].grades
	for i = 1, current.level do
		for _, owned in ipairs(grades[i].permissions) do
			if owned == permission then return true end
		end
	end
	return false
end

function Jobs.HandleDisconnect(ply)
	local key = playerKey(ply)
	local record = key and records[key]
	if not record then return end
	if ply:IsBot() or Jobs.Config.reconnectGrace <= 0 then
		records[key] = nil
	else
		record.leftAt = CurTime()
	end
end

local function assignDefault(ply)
	if Jobs.Config.defaultJob then return Jobs.Assign(ply, Jobs.Config.defaultJob) end
end

function Jobs.HandleJoin(ply)
	if not isActive() or not playerKey(ply) then return end
	purge()
	local record = records[ply:SteamID()]
	if record and record.leftAt then
		-- L'autorisation a pu être retirée pendant l'absence.
		if record.appointed or hasAccess(ply, definitions[record.jobId]) then
			record.leftAt = nil
			publish(ply, nil)
			return
		end
		records[ply:SteamID()] = nil
	end
	if not records[ply:SteamID()] then assignDefault(ply) end
end

-- Aucun de ces hooks ne doit renvoyer de valeur, sauf pour bloquer DarkRP.
hook.Add("PlayerDisconnected", "union_jobs.leave", function(ply)
	Jobs.HandleDisconnect(ply)
end)

hook.Add("PlayerInitialSpawn", "union_jobs.join", function(ply)
	-- Différé : les hooks passent avant le gamemode, qui doit d'abord préparer le joueur.
	timer.Simple(0, function() Jobs.HandleJoin(ply) end)
end)

hook.Add("PlayerCanChangeJob", "union_jobs.authority", function()
	if isActive() then return false end
end)
