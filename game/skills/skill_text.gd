class_name SkillText
extends RefCounted
## Ce que le livre de bord dit des spécialités. Le nom et l'effet de chaque compétence sont
## dans `Balance.skill_list`.

const SPECIALTIES: Dictionary[int, String] = {
	Skill.Specialty.SMUGGLING: "Contrebande",
	Skill.Specialty.PIRACY: "Piraterie",
	Skill.Specialty.MILITARY: "Militaire",
	Skill.Specialty.ROYAL_NAVY: "Marine royale",
	Skill.Specialty.PRIVATEERING: "Corsaire",
	Skill.Specialty.EAST_INDIA_TREATY: "Compagnie des Indes",
	Skill.Specialty.TREASURE_FLEET: "Flotte au trésor",
	Skill.Specialty.FAITH: "Foi",
	Skill.Specialty.FORTIFICATION: "Fortification",
}
const PROMISES: Dictionary[int, String] = {
	Skill.Specialty.SMUGGLING: "Du butin écoulé en secret vers l'Europe",
	Skill.Specialty.PIRACY: "De près, sans pitié, et de belles prises",
	Skill.Specialty.MILITARY: "Une armée dure, rejointe par des déserteurs",
	Skill.Specialty.ROYAL_NAVY: "De gros navires, solides et bien armés",
	Skill.Specialty.PRIVATEERING: "Aborder l'ennemi et garder ses navires",
	Skill.Specialty.EAST_INDIA_TREATY: "Un riche commerce, sans le voyage",
	Skill.Specialty.TREASURE_FLEET: "Des galions solides, un riche commerce",
	Skill.Specialty.FAITH: "Une colonie prospère, des soldats fervents",
	Skill.Specialty.FORTIFICATION: "Des murs solides et bien gardés",
}
const CAPTAINS: Dictionary[int, String] = {
	Skill.Specialty.SMUGGLING: "Capitaine contrebandier",
	Skill.Specialty.PIRACY: "Capitaine pirate",
	Skill.Specialty.MILITARY: "Capitaine de guerre",
	Skill.Specialty.ROYAL_NAVY: "Capitaine de vaisseau",
	Skill.Specialty.PRIVATEERING: "Capitaine corsaire",
	Skill.Specialty.EAST_INDIA_TREATY: "Capitaine marchand",
	Skill.Specialty.TREASURE_FLEET: "Capitaine de galion",
	Skill.Specialty.FAITH: "Capitaine de la Foi",
	Skill.Specialty.FORTIFICATION: "Capitaine de place forte",
}
const STAGES: Array[String] = ["I", "II", "III"]


## « 2 PC »
static func price(points: int) -> String:
	return "%d PC" % points
