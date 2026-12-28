class_name ShipType
extends RefCounted
## Type d'un navire. Chaque civilisation construit le sien ; un navire capturé garde
## son type.

enum { FRIGATE, GALLEON, BRIG, PIROGUE }

const ALL: Array[int] = [FRIGATE, GALLEON, BRIG, PIROGUE]
const NAMES: Dictionary[int, String] = {
	FRIGATE: "Frégate",
	GALLEON: "Galion",
	BRIG: "Brigantin",
	PIROGUE: "Grande pirogue",
}


static func of_faction(faction: int) -> int:
	match faction:
		Faction.SPANISH:
			return GALLEON
		Faction.PIRATE:
			return BRIG
		Faction.ISLANDER:
			return PIROGUE
	return FRIGATE
