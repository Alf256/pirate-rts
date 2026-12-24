class_name Building
extends RefCounted
## Bâtiments qu'une unité de colons peut ajouter à son port.

enum { WAREHOUSE, SHIPYARD, TOWER, HOUSE }

const NONE: int = -1
const ALL: Array[int] = [WAREHOUSE, SHIPYARD, TOWER, HOUSE]
const NAMES: Dictionary[int, String] = {
	WAREHOUSE: "Entrepôt",
	SHIPYARD: "Chantier naval",
	TOWER: "Tour",
	HOUSE: "Maison",
}
