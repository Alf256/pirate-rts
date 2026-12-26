class_name SkillArt
extends RefCounted
## Images du livre de bord : la scène et le cachet de chaque spécialité, l'icône de chaque
## compétence.

const PLATES: Dictionary[int, Texture2D] = {
	Skill.Specialty.SMUGGLING: preload("res://assets/skills/plate_smuggling.webp"),
	Skill.Specialty.PIRACY: preload("res://assets/skills/plate_piracy.webp"),
	Skill.Specialty.MILITARY: preload("res://assets/skills/plate_military.webp"),
	Skill.Specialty.ROYAL_NAVY: preload("res://assets/skills/plate_royal_navy.webp"),
	Skill.Specialty.PRIVATEERING: preload("res://assets/skills/plate_privateering.webp"),
	Skill.Specialty.EAST_INDIA_TREATY: preload("res://assets/skills/plate_east_india_treaty.webp"),
	Skill.Specialty.TREASURE_FLEET: preload("res://assets/skills/plate_treasure_fleet.webp"),
	Skill.Specialty.FAITH: preload("res://assets/skills/plate_faith.webp"),
	Skill.Specialty.FORTIFICATION: preload("res://assets/skills/plate_fortification.webp"),
}
const SEALS: Dictionary[int, Texture2D] = {
	Skill.Specialty.SMUGGLING: preload("res://assets/skills/seal_smuggling.png"),
	Skill.Specialty.PIRACY: preload("res://assets/skills/seal_piracy.png"),
	Skill.Specialty.MILITARY: preload("res://assets/skills/seal_military.png"),
	Skill.Specialty.ROYAL_NAVY: preload("res://assets/skills/seal_royal_navy.png"),
	Skill.Specialty.PRIVATEERING: preload("res://assets/skills/seal_privateering.png"),
	Skill.Specialty.EAST_INDIA_TREATY: preload("res://assets/skills/seal_east_india_treaty.png"),
	Skill.Specialty.TREASURE_FLEET: preload("res://assets/skills/seal_treasure_fleet.png"),
	Skill.Specialty.FAITH: preload("res://assets/skills/seal_faith.png"),
	Skill.Specialty.FORTIFICATION: preload("res://assets/skills/seal_fortification.png"),
}


static func icon(skill: Skill) -> Texture2D:
	return load("res://assets/skills/icons/%s.png" % skill.id)
