class_name Skill
extends RefCounted
## Une compétence : son étage, les spécialités dont l'arbre la porte et ce qu'elle change.
## Toutes sont dans `Balance.skill_list`, où en ajouter une ne demande qu'une entrée de
## plus. Leur achat est dans `SkillSystem`.

enum Specialty {
	NONE,
	SMUGGLING, PIRACY, MILITARY,
	ROYAL_NAVY, PRIVATEERING, EAST_INDIA_TREATY,
	TREASURE_FLEET, FAITH, FORTIFICATION,
}

const STAGE_COUNT: int = 3
## Les trois spécialités de chaque camp jouable, dans l'ordre des feuilles à signer.
const SPECIALTIES: Dictionary[int, Array] = {
	Faction.ENGLISH: [],
	Faction.ISLANDER: [],
	Faction.PIRATE: [Specialty.SMUGGLING, Specialty.PIRACY, Specialty.MILITARY],
	Faction.FRENCH: [
		Specialty.ROYAL_NAVY, Specialty.PRIVATEERING, Specialty.EAST_INDIA_TREATY,
	],
	Faction.SPANISH: [Specialty.TREASURE_FLEET, Specialty.FAITH, Specialty.FORTIFICATION],
}

## Aussi le nom de son icône.
var id: StringName
var title: String
## Rang de son étage, à partir de 0.
var stage: int
## Spécialités qui l'offrent.
var specialties: Array[int] = []
## Ce qu'elle multiplie. Une vitesse divise le temps qu'elle raccourcit.
var factors: Dictionary[StringName, float] = {}
## Ce qu'elle ajoute.
var bonuses: Dictionary[StringName, int] = {}

var _effect: String


## `p_effect` : ce que lit le joueur. `%d` y devient la valeur du premier effet, en pour
## cent si c'est un facteur.
static func create(
	p_id: StringName, p_title: String, p_effect: String, p_stage: int,
	p_specialties: Array[int], p_factors: Dictionary[StringName, float],
	p_bonuses: Dictionary[StringName, int] = {}
) -> Skill:
	var skill := Skill.new()
	skill.id = p_id
	skill.title = p_title
	skill._effect = p_effect
	skill.stage = p_stage
	skill.specialties = p_specialties
	skill.factors = p_factors
	skill.bonuses = p_bonuses
	return skill


## Ces compétences par leur nom, dans le même ordre.
static func by_id(skills: Array[Skill]) -> Dictionary[StringName, Skill]:
	var named: Dictionary[StringName, Skill] = {}
	for skill: Skill in skills:
		named[skill.id] = skill
	return named


func effect_text() -> String:
	if not _effect.contains("%d"):
		return _effect
	if not bonuses.is_empty():
		return _effect % absi(bonuses.values()[0] as int)
	var factor: float = factors.values()[0]
	return _effect % roundi((maxf(factor, 1.0 / factor) - 1.0) * 100.0)
