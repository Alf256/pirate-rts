class_name Building
extends RefCounted
## Bâtiments qu'une unité de colons peut ajouter à son port.

enum {
	WAREHOUSE, SHIPYARD, TOWER, HOUSE, DISTILLERY, CLOTH_WORKSHOP, POWDER_MILL,
	TRADING_POST, MISSION, TAVERN,
}

const NONE: int = -1
## Ceux de tous les camps, dans l'ordre du menu.
const COMMON: Array[int] = [
	WAREHOUSE, SHIPYARD, TOWER, HOUSE, DISTILLERY, CLOTH_WORKSHOP, POWDER_MILL,
]
## Bâtiment qu'un camp est seul à construire. `UniqueBuilding` en donne l'effet.
const UNIQUE: Dictionary[int, int] = {
	Faction.FRENCH: TRADING_POST,
	Faction.SPANISH: MISSION,
	Faction.PIRATE: TAVERN,
}
## Ce que fabriquent les bâtiments de raffinage.
const PRODUCTS: Dictionary[int, int] = {
	DISTILLERY: Goods.RUM,
	CLOTH_WORKSHOP: Goods.CLOTH,
	POWDER_MILL: Goods.GUNPOWDER,
}
const NAMES: Dictionary[int, String] = {
	WAREHOUSE: "Entrepôt",
	SHIPYARD: "Chantier naval",
	TOWER: "Tour",
	HOUSE: "Maison",
	DISTILLERY: "Distillerie",
	CLOTH_WORKSHOP: "Atelier de toile",
	POWDER_MILL: "Poudrière",
	TRADING_POST: "Comptoir",
	MISSION: "Mission",
	TAVERN: "Taverne",
}


## Camp dont ce bâtiment a l'allure : un bâtiment unique pris garde celle de son camp.
static func style_of(building: int, faction: int) -> int:
	var builder: Variant = UNIQUE.find_key(building)
	return faction if builder == null else builder as int


## Tout ce que ce camp peut construire.
static func of_faction(faction: int) -> Array[int]:
	var buildings: Array[int] = COMMON.duplicate()
	if UNIQUE.has(faction):
		buildings.append(UNIQUE[faction])
	return buildings
