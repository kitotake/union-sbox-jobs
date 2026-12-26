-- Grades du plus bas au plus haut. Les permissions d'un grade sont héritées par les grades supérieurs.
-- Les salaires sont indicatifs : rien n'est versé.
return {
	{
		id = "citizen",
		name = "Citoyen",
		description = "Vit en ville et cherche sa voie.",
		grades = { { id = "resident", name = "Résident", salary = 45 } },
	},
	{
		id = "medic",
		name = "Médecin",
		description = "Soigne les habitants et intervient sur les urgences.",
		maxPlayers = 3,
		grades = {
			{ id = "intern", name = "Interne", salary = 80, permissions = { "medic.heal" } },
			{ id = "chief", name = "Chef de service", salary = 120, canManage = true },
		},
	},
	{
		id = "police",
		name = "Policier",
		description = "Fait respecter la loi. Accès sur autorisation.",
		maxPlayers = 4,
		grades = {
			{ id = "recruit", name = "Recrue", salary = 75, permissions = { "police.radio" } },
			{ id = "officer", name = "Agent", salary = 95, permissions = { "police.arrest" } },
			{ id = "captain", name = "Capitaine", salary = 130, canManage = true },
		},
		access = { permission = "union_jobs.join.police" },
	},
}
