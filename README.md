# Union s&box Jobs 0.2.0

Métiers, grades et permissions de Union-RP, gérés côté serveur, stockés en mémoire.

**État : code et auto-test fournis; l’auto-test n’a pas été exécuté ici et le module n’a pas encore été validé dans s&box.** Voir « Validation en jeu ».

## Prérequis

- Runtime `roleplaydev.roleplay`, Lua API 1 ([documentation](https://sboxroleplaydev.github.io/Documentation/)).
- Addon `union_framework` `^0.1.0` et gamemode `unionrp` (l’addon ne se charge pas sans eux).
- Service serveur : `UnionFramework.Services.Get("jobs")` après initialisation.
- Module `permissions` du gamemode `base`. Absent : tout accès protégé est refusé.

## Installation

1. Copier `lua/addons/union_jobs/` dans le dossier `roleplay/lua/addons/union_jobs/` des données du serveur.
2. Démarrer `unionrp`, puis vérifier avec `rp_addons` que `union_jobs` est chargé.
3. Exécuter `rp ujob selftest` (voir « Validation en jeu »).

## Autorité sur les métiers

`sv_config.lua`, clé `authority` :

| Valeur | Effet |
|---|---|
| `"union_jobs"` (défaut) | Ce module fait autorité. Le hook `PlayerCanChangeJob` de DarkRP renvoie `false`. |
| `"darkrp"` | Ce module est inactif : toute modification renvoie `module_inactive`. |

Si `unionrp` dérive de `darkrp`, le blocage ne couvre que ce qui passe par ce hook. Un appel serveur direct à
`DarkRP.SetJob` n’est pas intercepté, et le métier, le salaire et le HUD DarkRP restent ceux de DarkRP.
Les métiers créés avec `DarkRP.createJob` ne sont pas importés (aucune API documentée pour les lister) :
il faut les redéclarer ici.

## Configuration

| Clé | Défaut | Rôle |
|---|---|---|
| `defaultJob` | `"citizen"` | Métier à l’arrivée et après un départ ou une révocation ; `false` : aucun |
| `reconnectGrace` | `300` | Secondes de réservation du métier, du grade et de la place |
| `changeCooldown` | `10` | Secondes entre deux changements demandés par un joueur |

## Métiers et grades

Définis dans `sv_definitions.lua`. Les grades vont du plus bas au plus haut.

| Métier | Places | Grades | Accès |
|---|---|---|---|
| `citizen` | illimité | `resident` | libre |
| `medic` | 3 | `intern`, `chief` | libre |
| `police` | 4 | `recruit`, `officer`, `captain` | `union_jobs.join.police` |

```lua
UnionFramework.Jobs.Register({
	id = "taxi", name = "Chauffeur", maxPlayers = 2,
	grades = {
		{ id = "driver", name = "Chauffeur", salary = 60, permissions = { "taxi.drive" } },
		{ id = "boss", name = "Patron", salary = 90, canManage = true },
	},
	access = {
		permission = "union_jobs.join.taxi", -- à déclarer avec permissions.Register (fichier sh_)
		conditions = { { id = "human", description = "Joueur humain", check = function(ply) return not ply:IsBot() end } },
	},
})
```

## Permissions

| Qui | Peut |
|---|---|
| Joueur | rejoindre un métier accessible, le quitter |
| Grade `canManage` | promouvoir et rétrograder **sous son propre grade**, révoquer un grade inférieur, dans son métier |
| `union_jobs.manage` (groupe admin) | nommer, révoquer et changer tout grade, sur les joueurs que `permissions.CanTarget` autorise |
| Console serveur | tout |

`union_jobs.join.police` est accordée par défaut au groupe admin. Pour l’ouvrir : `permissions.Grant(groupe, ...)`.
Une nomination par un responsable ignore la permission et les conditions d’accès, pas la limite de places.

Pour brancher un autre système de droits :
`Jobs.SetPermissionChecker(function(ply, permission) return false end)` (`true` autorise).

## Commandes

```
rp ujob list | info | join <métier> | quit
rp ujob set <joueur> <métier> | grade <joueur> <grade> | promote <joueur> | demote <joueur> | revoke <joueur>
rp ujob selftest
```

`<joueur>` : SteamID exact ou fragment de nom désignant un seul joueur.

## API serveur (`UnionFramework.Jobs`)

Les fonctions de modification renvoient `ok, code` ; `GetErrorMessage(code)` donne le texte français.

**Code de confiance** (aucune vérification de l’auteur) :
`Register(def)`, `Unregister(jobId)`, `Assign(ply, jobId [, { appointed = true }])`, `Unassign(ply)`,
`SetGrade(ply, gradeId)`, `Promote(ply)`, `Demote(ply)`.

**Demandes d’un joueur** (droits vérifiés) :
`PlayerJoin(ply, jobId)`, `PlayerQuit(ply)`, `AdminAssign(actor, target, jobId)`,
`AdminSetGrade(actor, target, gradeId)`, `AdminPromote(actor, target)`, `AdminDemote(actor, target)`,
`AdminRevoke(actor, target)`. `actor` est le joueur fourni par le serveur, ou `Jobs.CONSOLE`.

**Lecture** :
`Get(jobId)`, `GetAll()`, `GetPlayerJob(ply)` (`jobId, jobName, gradeId, gradeName, level, salary, canManage`),
`GetMembers(jobId)`, `HasPermission(ply, "police.arrest")`, `CheckPermission(ply, permission)`.

```lua
local Jobs = UnionFramework.Jobs

if Jobs.HasPermission(officer, "police.arrest") then --[[ ... ]] end

hook.Add("UnionJobChanged", "mon_module.jobs", function(ply, previous, current)
	-- previous et current : table de GetPlayerJob, ou nil. Ne rien renvoyer.
end)
```

Côté client, les NW vars `union_jobs.job` et `union_jobs.grade` sont en lecture seule.

Codes : `assigned`, `unassigned`, `grade_changed`, `unchanged`, `registered`, `unregistered`,
`invalid_player`, `unknown_job`, `unknown_grade`, `access_denied`, `job_full`, `no_job`, `max_grade`,
`min_grade`, `not_allowed`, `cooldown`, `module_inactive`, `duplicate_job`, `job_in_use`,
`invalid_definition`, `invalid_slots`, `invalid_grades`, `invalid_access`.

## Limites

- Aucune persistance : tout est perdu au redémarrage ou au changement de carte.
- Changer de métier remet au grade d’entrée ; aucun historique ni bannissement de métier.
- Les conditions sont vérifiées à l’attribution et à la reconnexion, pas en continu.
- Aucun salaire versé ; pas de tenues, d’armes ni d’interface en jeu.
- Les permissions du Union Framework ne sont pas intégrées (son dépôt n’a pas pu être lu).

## Validation en jeu

`rp ujob selftest` (console ou `union_jobs.manage`, hôte requis pour créer les bots) vérifie avec deux bots :
enregistrement, métier par défaut, attribution, places, refus, grades, permissions, NW var, retrait et déconnexion.
Attendu : `0 échecs`.

À faire manuellement avec de vrais clients :

1. Se connecter en joueur simple : `rp ujob info` indique Citoyen ; `rp ujob join police` est refusé.
2. Essayer `rp ujob set <soi> police` : refusé.
3. Se faire nommer et promouvoir, se déconnecter, revenir avant 5 minutes : même métier et même grade.
4. Recommencer après le délai : retour à Citoyen.
5. Vérifier qu’un admin ne peut pas agir sur un superadmin (`permissions.CanTarget`); si cette API n’est pas disponible, l’action doit être refusée.
6. Vérifier que `ply:SteamID()` est identique avant et après reconnexion.
7. Si DarkRP est présent : le menu F4 et `/job` sont bloqués, et l’arrivée d’un joueur fonctionne toujours.

## Démonstration React

Données fictives, indépendante du module Lua et **non connectée au jeu**. Node.js 18, 20 ou 22+.

```sh
cd ui-demo
npm ci
npm run dev
```
