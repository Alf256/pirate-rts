class_name Building
extends RefCounted
## Bâtiments qu'une unité de colons peut ajouter à son port. `HOUSE` désigne la maison
## d'une exploitation, bâtie avec elle : voir `Farmhouse`.

enum {
	WAREHOUSE, SHIPYARD, TOWER, HOUSE, DISTILLERY, CLOTH_WORKSHOP, POWDER_MILL,
	FUR_HOUSE, MISSION, TAVERN,
	MUSKETEERS_HALL, PRESIDIO,
	TRADING_POST,
	ROYAL_ARSENAL, MINT, WRECKERS_LIGHT,
	LIGHTHOUSE,
	SAWMILL,
}

const NONE: int = -1
## Un cran de rotation, et combien font un tour.
const TURN_ANGLE: float = TAU / 24.0
const TURNS: int = 24
## Ceux de tous les camps, dans l'ordre du menu.
const COMMON: Array[int] = [
	WAREHOUSE, SHIPYARD, TOWER, DISTILLERY, CLOTH_WORKSHOP, POWDER_MILL, SAWMILL,
]
## Bâtiments qu'un camp est seul à construire, et ce camp. `UniqueBuilding` en donne l'effet.
const UNIQUE: Dictionary[int, int] = {
	FUR_HOUSE: Faction.FRENCH,
	ROYAL_ARSENAL: Faction.FRENCH,
	MISSION: Faction.SPANISH,
	MINT: Faction.SPANISH,
	WRECKERS_LIGHT: Faction.PIRATE,
}
## Caserne de chaque camp, une par port. `Barracks` en donne l'effet.
const BARRACKS: Dictionary[int, int] = {
	Faction.FRENCH: MUSKETEERS_HALL,
	Faction.SPANISH: PRESIDIO,
	Faction.PIRATE: TAVERN,
}
## Camps qui commercent avec leur métropole. `TradingPostSystem` donne l'effet du comptoir.
## Ils bâtissent aussi le phare ; les pirates ont celui des naufrageurs.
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
	TRADING_POST: "Comptoir commercial",
	ROYAL_ARSENAL: "Arsenal royal",
	MINT: "Hôtel des monnaies",
	WRECKERS_LIGHT: "Phare des naufrageurs",
	LIGHTHOUSE: "Phare",
	SAWMILL: "Scierie",
}


## `Lighthouse` en donne l'effet.
static func is_lighthouse(building: int) -> bool:
	return building in [LIGHTHOUSE, WRECKERS_LIGHT]


static func is_barracks(building: int) -> bool:
	return building in BARRACKS.values()


## Faux pour un chantier naval : sa cale reste face à l'eau.
static func can_turn(building: int) -> bool:
	return building != SHIPYARD


## Une scierie se choisit avec les exploitations et s'améliore comme elles.
static func is_exploitation(building: int) -> bool:
	return building == SAWMILL


## Vrai si des porteurs lui apportent des ressources par une route.
static func is_supplied(building: int) -> bool:
	return building == SHIPYARD or building in PRODUCTS or is_barracks(building)


## Camp dont ce bâtiment a l'allure : un bâtiment unique ou une caserne pris gardent celle
## de leur camp.
static func style_of(building: int, faction: int) -> int:
	if is_barracks(building):
		return BARRACKS.find_key(building)
	return UNIQUE.get(building, faction)


## Tout ce que ce camp peut construire.
static func of_faction(faction: int) -> Array[int]:
	var buildings: Array[int] = COMMON.duplicate()
	if faction in TRADERS:
		buildings.append(TRADING_POST)
		buildings.append(LIGHTHOUSE)
	if BARRACKS.has(faction):
		buildings.append(BARRACKS[faction])
	for building: int in UNIQUE:
		if UNIQUE[building] == faction:
			buildings.append(building)
	return buildings
