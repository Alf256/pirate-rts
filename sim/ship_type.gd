class_name ShipType
extends RefCounted
## Type d'un navire. Chaque civilisation construit le sien ; un navire capturé garde
## son type.

enum { FRIGATE, GALLEON, BRIG }

const ALL: Array[int] = [FRIGATE, GALLEON, BRIG]
const NAMES: Dictionary[int, String] = {
	FRIGATE: "Frégate",
	GALLEON: "Galion",
	BRIG: "Brigantin",
}


static func of_faction(faction: int) -> int:
	match faction:
		Faction.SPANISH:
			return GALLEON
		Faction.PIRATE, Faction.ISLANDER:
			return BRIG
	return FRIGATE
