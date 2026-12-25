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
## Capacité unique, déclenchée par le joueur.
const ABILITIES: Dictionary[int, String] = {
	FRIGATE: "Virement de bord",
	GALLEON: "Muraille",
	BRIG: "Toutes voiles dehors",
}


static func of_faction(faction: int) -> int:
	match faction:
		Faction.SPANISH:
			return GALLEON
		Faction.PIRATE:
			return BRIG
	return FRIGATE
