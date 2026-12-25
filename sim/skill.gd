class_name Skill
extends RefCounted
## Spécialité qu'un joueur choisit une fois, et les huit compétences de son arbre, sur
## trois étages. Leur effet est dans `Balance`, leur achat dans `SkillSystem`.

enum Specialty { NONE, MILITARY, NAVAL, ECONOMIC }
enum {
	FORCED_MARCH, STEADY_PAY, RAMPARTS, VOLLEY_FIRE, VETERANS, SIEGE, GRAND_ARMY, ELITE,
	FAIR_WIND, CARPENTERS, DRY_DOCKS, GUNNERS, SOLID_OAK, HANDLING, ADMIRALTY, SPYGLASS,
	GOOD_HARVESTS, FULL_STORES, GOOD_ROADS, WORKSHOPS, TRADE, FOREMEN, THRIVING_COLONY,
	EAST_INDIA_COMPANY,
}

## Compétences de chaque étage, du premier au dernier.
const STAGES: Dictionary[int, Array] = {
	Specialty.MILITARY: [
		[FORCED_MARCH, STEADY_PAY, RAMPARTS], [VOLLEY_FIRE, VETERANS, SIEGE], [GRAND_ARMY, ELITE],
	],
	Specialty.NAVAL: [
		[FAIR_WIND, CARPENTERS, DRY_DOCKS], [GUNNERS, SOLID_OAK, HANDLING], [ADMIRALTY, SPYGLASS],
	],
	Specialty.ECONOMIC: [
		[GOOD_HARVESTS, FULL_STORES, GOOD_ROADS], [WORKSHOPS, TRADE, FOREMEN],
		[THRIVING_COLONY, EAST_INDIA_COMPANY],
	],
}


static func specialty_of(skill: int) -> int:
	return STAGES.find_key(STAGES.values().filter(
		func(stages: Array) -> bool:
			return stages.any(func(stage: Array) -> bool: return skill in stage)
	)[0])


## Rang de l'étage de cette compétence, à partir de 0.
static func stage_of(skill: int) -> int:
	return STAGES[specialty_of(skill)].find_custom(
		func(stage: Array) -> bool: return skill in stage
	)


## Compétences de cet étage que ce joueur a déjà.
static func learned_in(player: Player, stage: int) -> int:
	return player.skills.filter(func(skill: int) -> bool: return stage_of(skill) == stage).size()
