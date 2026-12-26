class_name SkillArt
extends RefCounted
## Images du livre de bord : la scène et le cachet de chaque spécialité, l'icône de chaque
## compétence.

const PLATES: Dictionary[int, Texture2D] = {
	Skill.Specialty.ECONOMIC: preload("res://assets/skills/plate_economic.webp"),
	Skill.Specialty.MILITARY: preload("res://assets/skills/plate_military.webp"),
	Skill.Specialty.NAVAL: preload("res://assets/skills/plate_naval.webp"),
}
const SEALS: Dictionary[int, Texture2D] = {
	Skill.Specialty.ECONOMIC: preload("res://assets/skills/seal_economic.png"),
	Skill.Specialty.MILITARY: preload("res://assets/skills/seal_military.png"),
	Skill.Specialty.NAVAL: preload("res://assets/skills/seal_naval.png"),
}
const ICONS: Dictionary[int, Texture2D] = {
	Skill.FORCED_MARCH: preload("res://assets/skills/icons/forced_march.png"),
	Skill.STEADY_PAY: preload("res://assets/skills/icons/steady_pay.png"),
	Skill.RAMPARTS: preload("res://assets/skills/icons/ramparts.png"),
	Skill.VOLLEY_FIRE: preload("res://assets/skills/icons/volley_fire.png"),
	Skill.VETERANS: preload("res://assets/skills/icons/veterans.png"),
	Skill.SIEGE: preload("res://assets/skills/icons/siege.png"),
	Skill.GRAND_ARMY: preload("res://assets/skills/icons/grand_army.png"),
	Skill.ELITE: preload("res://assets/skills/icons/elite.png"),
	Skill.FAIR_WIND: preload("res://assets/skills/icons/fair_wind.png"),
	Skill.CARPENTERS: preload("res://assets/skills/icons/carpenters.png"),
	Skill.DRY_DOCKS: preload("res://assets/skills/icons/dry_docks.png"),
	Skill.GUNNERS: preload("res://assets/skills/icons/gunners.png"),
	Skill.SOLID_OAK: preload("res://assets/skills/icons/solid_oak.png"),
	Skill.HANDLING: preload("res://assets/skills/icons/handling.png"),
	Skill.ADMIRALTY: preload("res://assets/skills/icons/admiralty.png"),
	Skill.SPYGLASS: preload("res://assets/skills/icons/spyglass.png"),
	Skill.GOOD_HARVESTS: preload("res://assets/skills/icons/good_harvests.png"),
	Skill.FULL_STORES: preload("res://assets/skills/icons/full_stores.png"),
	Skill.GOOD_ROADS: preload("res://assets/skills/icons/good_roads.png"),
	Skill.WORKSHOPS: preload("res://assets/skills/icons/workshops.png"),
	Skill.TRADE: preload("res://assets/skills/icons/trade.png"),
	Skill.FOREMEN: preload("res://assets/skills/icons/foremen.png"),
	Skill.THRIVING_COLONY: preload("res://assets/skills/icons/thriving_colony.png"),
	Skill.EAST_INDIA_COMPANY: preload("res://assets/skills/icons/east_india_company.png"),
}
