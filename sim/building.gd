class_name Building
extends RefCounted
## Bâtiments qu'une unité de colons peut ajouter à son port.

enum {
	WAREHOUSE, SHIPYARD, TOWER, HOUSE, DISTILLERY, CLOTH_WORKSHOP, POWDER_MILL,
	FUR_HOUSE, MISSION, TAVERN,
	MUSKETEERS_HALL, PRESIDIO, HIDEOUT,
	TRADING_POST,
}

const NONE: int = -1
## Ceux de tous les camps, dans l'ordre du menu.
const COMMON: Array[int] = [
	WAREHOUSE, SHIPYARD, TOWER, HOUSE, DISTILLERY, CLOTH_WORKSHOP, POWDER_MILL,
]
## Bâtiment qu'un camp est seul à construire. `UniqueBuilding` en donne l'effet.
const UNIQUE: Dictionary[int, int] = {
	Faction.FRENCH: FUR_HOUSE,
	Faction.SPANISH: MISSION,
	Faction.PIRATE: TAVERN,
}
## Caserne de chaque camp, une par port. `Barracks` en donne l'effet.
const BARRACKS: Dictionary[int, int] = {
	Faction.FRENCH: MUSKETEERS_HALL,
	Faction.SPANISH: PRESIDIO,
	Faction.PIRATE: HIDEOUT,
}
## Camps qui commercent avec leur métropole. `TradingPostSystem` donne l'effet du comptoir.
const TRADERS: Array[int] = [Faction.FRENCH, Faction.SPANISH]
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
	FUR_HOUSE: "Maison des fourrures",
	MISSION: "Mission",
	TAVERN: "Taverne",
	MUSKETEERS_HALL: "Hôtel des mousquetaires",
	PRESIDIO: "Presidio",
	HIDEOUT: "Repaire",
	TRADING_POST: "Comptoir commercial",
}


static func is_barracks(building: int) -> bool:
	return building in BARRACKS.values()


## Vrai si des porteurs lui apportent des ressources par une route.
static func is_supplied(building: int) -> bool:
	return building == SHIPYARD or building in PRODUCTS or is_barracks(building)


## Camp dont ce bâtiment a l'allure : un bâtiment unique ou une caserne pris gardent celle
## de leur camp.
static func style_of(building: int, faction: int) -> int:
	var owners: Dictionary[int, int] = BARRACKS if is_barracks(building) else UNIQUE
	var builder: Variant = owners.find_key(building)
	return faction if builder == null else builder as int


## Tout ce que ce camp peut construire.
static func of_faction(faction: int) -> Array[int]:
	var buildings: Array[int] = COMMON.duplicate()
	if faction in TRADERS:
		buildings.append(TRADING_POST)
	if BARRACKS.has(faction):
		buildings.append(BARRACKS[faction])
	if UNIQUE.has(faction):
		buildings.append(UNIQUE[faction])
	return buildings
