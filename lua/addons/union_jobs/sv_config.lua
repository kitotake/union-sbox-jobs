UnionFramework.Jobs.Config = {
	-- Système qui fait autorité sur les métiers :
	--   "union_jobs" : ce module ; les changements de métier DarkRP sont bloqués.
	--   "darkrp"     : ce module reste inactif (aucune modification possible).
	authority = "union_jobs",
	defaultJob = "citizen",  -- false : aucun métier par défaut
	reconnectGrace = 300,    -- secondes pendant lesquelles métier, grade et place sont réservés
	changeCooldown = 10,     -- secondes entre deux changements demandés par un joueur
}
