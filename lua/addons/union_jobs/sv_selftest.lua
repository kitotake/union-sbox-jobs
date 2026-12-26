-- Autotest dans le runtime réel, avec des bots. rp ujob selftest
local Jobs = UnionFramework.Jobs
local JOB = "union_selftest"
local running = false

function Jobs.RunSelfTest(reply)
	if running then return reply("Autotest déjà en cours.") end
	if Jobs.Config.authority ~= "union_jobs" then return reply(Jobs.GetErrorMessage("module_inactive")) end
	running = true

	local passed, failed, bots = 0, 0, {}
	local function check(name, condition)
		if condition then passed = passed + 1 else failed = failed + 1 end
		reply((condition and "[OK]    " or "[ÉCHEC] ") .. name)
	end
	local function expect(name, code, ok, got)
		check(name .. " -> " .. tostring(got), got == code)
	end
	local function finish()
		Jobs.Unregister(JOB)
		running = false
		reply("Autotest : " .. passed .. " réussis, " .. failed .. " échecs.")
	end

	for i = 1, 2 do bots[i] = player.CreateBot("JobTest" .. i) end
	if not bots[1] or not bots[2] then
		check("création de deux bots", false)
		for _, bot in pairs(bots) do bot:Kick() end
		return finish()
	end

	timer.Simple(1, function()
		local ran, err = pcall(function()
			local a, b = bots[1], bots[2]
			expect("enregistrement", "registered", Jobs.Register({
				id = JOB, name = "Autotest", maxPlayers = 1,
				grades = {
					{ id = "one", name = "Un", salary = 1, permissions = { "selftest.use" } },
					{ id = "two", name = "Deux", salary = 2 },
				},
			}))
			check("métier par défaut à l'arrivée",
				not Jobs.Config.defaultJob or (Jobs.GetPlayerJob(a) or {}).jobId == Jobs.Config.defaultJob)
			expect("attribution", "assigned", Jobs.Assign(a, JOB))
			expect("métier complet", "job_full", Jobs.Assign(b, JOB))
			expect("métier inconnu", "unknown_job", Jobs.Assign(b, "nope"))
			expect("police refusée à un bot", "access_denied", Jobs.PlayerJoin(b, "police"))
			expect("promotion sans droit", "not_allowed", Jobs.AdminPromote(b, a))
			expect("promotion", "grade_changed", Jobs.Promote(a))
			expect("grade maximal", "max_grade", Jobs.Promote(a))
			check("permission héritée", Jobs.HasPermission(a, "selftest.use"))
			expect("rétrogradation", "grade_changed", Jobs.Demote(a))
			check("NW var du métier", a:GetNWString("union_jobs.job", "") == JOB)
			expect("retrait", "unassigned", Jobs.Unassign(a))
			expect("place libérée", "assigned", Jobs.Assign(b, JOB))
		end)
		if not ran then check("erreur Lua : " .. tostring(err), false) end
		for _, bot in ipairs(bots) do
			if IsValid(bot) then bot:Kick() end
		end
		timer.Simple(1, function()
			check("déconnexion libère la place", (Jobs.Get(JOB) or {}).members == 0)
			finish()
		end)
	end)
end
