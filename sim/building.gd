class_name Building
extends RefCounted
## Bâtiments qu'une unité de colons peut ajouter à son port, un de chaque.

enum { WAREHOUSE, SHIPYARD, TOWER }

const NONE: int = -1
const ALL: Array[int] = [WAREHOUSE, SHIPYARD, TOWER]
const NAMES: Dictionary[int, String] = {
	WAREHOUSE: "Entrepôt",
	SHIPYARD: "Chantier naval",
	TOWER: "Tour",
}
