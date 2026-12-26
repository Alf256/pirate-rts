class_name SkillText
extends RefCounted
## Ce que le livre de bord dit des spécialités et des compétences. Les nombres viennent de
## `Balance`.

const SPECIALTIES: Dictionary[int, String] = {
	Skill.Specialty.ECONOMIC: "Économique",
	Skill.Specialty.MILITARY: "Militaire",
	Skill.Specialty.NAVAL: "Navale",
}
const PROMISES: Dictionary[int, String] = {
	Skill.Specialty.ECONOMIC: "Des ports riches qui bâtissent vite",
	Skill.Specialty.MILITARY: "Une armée plus rapide et plus dure",
	Skill.Specialty.NAVAL: "Une flotte plus vive et plus solide",
}
const CAPTAINS: Dictionary[int, String] = {
	Skill.Specialty.ECONOMIC: "Capitaine marchand",
	Skill.Specialty.MILITARY: "Capitaine de guerre",
	Skill.Specialty.NAVAL: "Capitaine d'escadre",
}
const NAMES: Dictionary[int, String] = {
	Skill.FORCED_MARCH: "Marche forcée",
	Skill.STEADY_PAY: "Solde",
	Skill.RAMPARTS: "Remparts",
	Skill.VOLLEY_FIRE: "Tir groupé",
	Skill.VETERANS: "Vétérans",
	Skill.SIEGE: "Siège",
	Skill.GRAND_ARMY: "Grande armée",
	Skill.ELITE: "Élite",
	Skill.FAIR_WIND: "Bon vent",
	Skill.CARPENTERS: "Charpentiers",
	Skill.DRY_DOCKS: "Cales sèches",
	Skill.GUNNERS: "Canonniers",
	Skill.SOLID_OAK: "Chêne massif",
	Skill.HANDLING: "Manœuvre",
	Skill.ADMIRALTY: "Amirauté",
	Skill.SPYGLASS: "Longue-vue",
	Skill.GOOD_HARVESTS: "Bonnes récoltes",
	Skill.FULL_STORES: "Entrepôts pleins",
	Skill.GOOD_ROADS: "Bonnes routes",
	Skill.WORKSHOPS: "Ateliers",
	Skill.TRADE: "Négoce",
	Skill.FOREMEN: "Contremaîtres",
	Skill.THRIVING_COLONY: "Colonie prospère",
	Skill.EAST_INDIA_COMPANY: "Compagnie des Indes",
}
## `%d` : le nombre que donne `Balance`, en pour cent si c'est un facteur.
const EFFECTS: Dictionary[int, String] = {
	Skill.FORCED_MARCH: "Soldats %d %% plus rapides",
	Skill.STEADY_PAY: "Renforts %d %% plus rapides",
	Skill.RAMPARTS: "Bâtiments %d %% plus solides",
	Skill.VOLLEY_FIRE: "Tirs des soldats %d %% plus forts",
	Skill.VETERANS: "Recrues %d niveau plus haut",
	Skill.SIEGE: "Ports pris %d %% plus vite",
	Skill.GRAND_ARMY: "%d unité de soldats de plus",
	Skill.ELITE: "Unités spéciales %d niveau plus tôt",
	Skill.FAIR_WIND: "Navires %d %% plus rapides",
	Skill.CARPENTERS: "1 bois répare %d points de plus",
	Skill.DRY_DOCKS: "Navires construits %d %% plus vite",
	Skill.GUNNERS: "Canons rechargés %d %% plus vite",
	Skill.SOLID_OAK: "%d %% de coque en plus",
	Skill.HANDLING: "Capacité de retour %d %% plus vite",
	Skill.ADMIRALTY: "%d navire de plus",
	Skill.SPYGLASS: "Navires voient %d %% plus loin",
	Skill.GOOD_HARVESTS: "Récolte %d %% plus rapide",
	Skill.FULL_STORES: "%d place de plus par ressource",
	Skill.GOOD_ROADS: "Charrettes %d %% plus rapides",
	Skill.WORKSHOPS: "Recettes %d %% plus rapides",
	Skill.TRADE: "Commandes %d %% plus fréquentes",
	Skill.FOREMEN: "Chantiers %d %% plus rapides",
	Skill.THRIVING_COLONY: "%d charrette de chantier de plus par port",
	Skill.EAST_INDIA_COMPANY: "%d points de plus par export",
}
const STAGES: Array[String] = ["I", "II", "III"]


static func effect(skill: int, balance: Balance) -> String:
	var amount: int
	if balance.skill_bonuses.has(skill):
		amount = absi(balance.skill_bonuses[skill].values()[0] as int)
	else:
		var factor: float = balance.skill_effects[skill].values()[0]
		amount = roundi((maxf(factor, 1.0 / factor) - 1.0) * 100.0)
	return EFFECTS[skill] % amount


## « 2 PC »
static func price(points: int) -> String:
	return "%d PC" % points
