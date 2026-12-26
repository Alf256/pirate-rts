class_name SkillArt
extends RefCounted
## Images du livre de bord : la scène et le cachet de chaque spécialité, l'icône de chaque
## compétence.

const _ECONOMIC: Texture2D = preload("res://assets/skills/plate_economic.webp")
const _MILITARY: Texture2D = preload("res://assets/skills/plate_military.webp")
const _NAVAL: Texture2D = preload("res://assets/skills/plate_naval.webp")
const _ECONOMIC_SEAL: Texture2D = preload("res://assets/skills/seal_economic.png")
const _MILITARY_SEAL: Texture2D = preload("res://assets/skills/seal_military.png")
const _NAVAL_SEAL: Texture2D = preload("res://assets/skills/seal_naval.png")
const PLATES: Dictionary[int, Texture2D] = {
	Skill.Specialty.SMUGGLING: _ECONOMIC,
	Skill.Specialty.PIRACY: _NAVAL,
	Skill.Specialty.MILITARY: _MILITARY,
	Skill.Specialty.ROYAL_NAVY: _NAVAL,
	Skill.Specialty.PRIVATEERING: _MILITARY,
	Skill.Specialty.EAST_INDIA_TREATY: _ECONOMIC,
	Skill.Specialty.TREASURE_FLEET: _NAVAL,
	Skill.Specialty.FAITH: _ECONOMIC,
	Skill.Specialty.FORTIFICATION: _MILITARY,
}
const SEALS: Dictionary[int, Texture2D] = {
	Skill.Specialty.SMUGGLING: _ECONOMIC_SEAL,
	Skill.Specialty.PIRACY: _NAVAL_SEAL,
	Skill.Specialty.MILITARY: _MILITARY_SEAL,
	Skill.Specialty.ROYAL_NAVY: _NAVAL_SEAL,
	Skill.Specialty.PRIVATEERING: _MILITARY_SEAL,
	Skill.Specialty.EAST_INDIA_TREATY: _ECONOMIC_SEAL,
	Skill.Specialty.TREASURE_FLEET: _NAVAL_SEAL,
	Skill.Specialty.FAITH: _ECONOMIC_SEAL,
	Skill.Specialty.FORTIFICATION: _MILITARY_SEAL,
}


static func icon(skill: Skill) -> Texture2D:
	return load("res://assets/skills/icons/%s.png" % skill.id)
