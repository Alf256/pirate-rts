class_name GunType
extends RefCounted
## Sorte de canon d'un navire. Chaque camp en fabrique deux : une bonne de près, une bonne de
## loin. Un navire capturé garde les siens, donc un camp peut avoir ceux d'un autre.

enum { HEAVY_CANNON, GREAT_CULVERIN, SWIVEL_GUN, SAKER, PEDRERO, CULEBRINA }
## Ce que vaut un canon selon la distance : voir `Balance.gun_stats`.
enum { SHORT, LONG }

const NONE: int = -1
const ALL: Array[int] = [HEAVY_CANNON, GREAT_CULVERIN, SWIVEL_GUN, SAKER, PEDRERO, CULEBRINA]
## La courte portée de chaque camp, puis sa longue portée. Les Anglais, hors du prototype, ont
## les canons français.
const OF_FACTION: Dictionary[int, Array] = {
	Faction.ENGLISH: [HEAVY_CANNON, GREAT_CULVERIN],
	Faction.FRENCH: [HEAVY_CANNON, GREAT_CULVERIN],
	Faction.SPANISH: [PEDRERO, CULEBRINA],
	Faction.PIRATE: [SWIVEL_GUN, SAKER],
	Faction.ISLANDER: [SWIVEL_GUN, SAKER],
}
const NAMES: Dictionary[int, String] = {
	HEAVY_CANNON: "Canon de 24 livres",
	GREAT_CULVERIN: "Grande couleuvrine",
	SWIVEL_GUN: "Pierrier",
	SAKER: "Sacre",
	PEDRERO: "Pedrero",
	CULEBRINA: "Culebrina",
}

## Assez courts pour un bouton.
const SHORT_NAMES: Dictionary[int, String] = {
	HEAVY_CANNON: "24 livres",
	GREAT_CULVERIN: "Couleuvrine",
	SWIVEL_GUN: "Pierrier",
	SAKER: "Sacre",
	PEDRERO: "Pedrero",
	CULEBRINA: "Culebrina",
}


static func range_of(gun: int) -> int:
	return LONG if gun in [GREAT_CULVERIN, SAKER, CULEBRINA] else SHORT


static func of_faction(faction: int) -> Array[int]:
	var guns: Array[int] = []
	guns.assign(OF_FACTION[faction])
	return guns
