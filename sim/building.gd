class_name Building
extends RefCounted
## Bâtiments qu'un joueur peut ajouter à son port. `HOUSE` désigne la maison
## d'une exploitation, bâtie avec elle : voir `Farmhouse`.

enum {
	WAREHOUSE, SHIPYARD, TOWER, HOUSE, DISTILLERY, CLOTH_WORKSHOP, POWDER_MILL,
	FUR_HOUSE, MISSION, TAVERN,
	FORT,
	TRADING_POST,
	ROYAL_ARSENAL, MINT, WRECKERS_LIGHT,
	LIGHTHOUSE,
	SAWMILL,
	SMUGGLERS_POST,
	FISHING_HUT,
}

const NONE: int = -1
## Un cran de rotation, et combien font un tour.
const TURN_ANGLE: float = TAU / 24.0
const TURNS: int = 24
## Ceux de tous les camps, dans l'ordre du menu.
const COMMON: Array[int] = [
	WAREHOUSE, SHIPYARD, FORT, TOWER, DISTILLERY, CLOTH_WORKSHOP, POWDER_MILL, SAWMILL,
	FISHING_HUT,
]
## Tout ce que bâtissent les Indigènes, sans compter les exploitations des gisements.
const VILLAGE: Array[int] = [WAREHOUSE, SAWMILL, FISHING_HUT]
## Bâtiments qu'un camp est seul à construire, et ce camp. `UniqueBuilding` en donne l'effet.
const UNIQUE: Dictionary[int, int] = {
	FUR_HOUSE: Faction.FRENCH,
	ROYAL_ARSENAL: Faction.FRENCH,
	MISSION: Faction.SPANISH,
	MINT: Faction.SPANISH,
	WRECKERS_LIGHT: Faction.PIRATE,
}
## Où chaque camp recrute, un par port. `Barracks` en donne l'effet. Les Indigènes n'en ont pas :
## leurs villages recrutent.
const BARRACKS: Dictionary[int, int] = {
	Faction.ENGLISH: FORT,
	Faction.FRENCH: FORT,
	Faction.SPANISH: FORT,
	Faction.PIRATE: TAVERN,
}
## Camps qui commercent avec leur métropole. `TradingPostSystem` donne l'effet du comptoir.
## Ils bâtissent aussi le phare ; les pirates ont celui des naufrageurs.
const TRADERS: Array[int] = [Faction.FRENCH, Faction.SPANISH]
## Bâtiments qu'une compétence débloque, et son nom. Pris par un joueur qui ne l'a pas, un
## comptoir pirate n'a pas d'effet ; un bâtiment unique garde le sien.
const UNLOCKED: Dictionary[int, StringName] = {
	SMUGGLERS_POST: &"smugglers_post", ROYAL_ARSENAL: &"royal_arsenal",
	FUR_HOUSE: &"fur_house",
}
## Ce que récoltent seuls les bâtiments qui sont des exploitations : voir `ExploitationSystem`.
const HARVESTS: Dictionary[int, int] = {SAWMILL: Goods.WOOD, FISHING_HUT: Goods.FOOD}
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
	FORT: "Fort",
	TRADING_POST: "Comptoir commercial",
	ROYAL_ARSENAL: "Arsenal royal",
	MINT: "Hôtel des monnaies",
	WRECKERS_LIGHT: "Phare des naufrageurs",
	LIGHTHOUSE: "Phare",
	SAWMILL: "Scierie",
	SMUGGLERS_POST: "Comptoir pirate",
	FISHING_HUT: "Cabane de pêcheur",
}


## Le nom de ce bâtiment dans ce camp.
static func title(building: int, faction: int) -> String:
	if building == FISHING_HUT and faction == Faction.ISLANDER:
		return "Village de pêche"
	return NAMES[building]


## `Lighthouse` en donne l'effet.
static func is_lighthouse(building: int) -> bool:
	return building in [LIGHTHOUSE, WRECKERS_LIGHT]


static func is_barracks(building: int) -> bool:
	return building in BARRACKS.values()


## Vrai s'il se bâtit au bord de l'eau, le long de la côte.
static func is_coastal(building: int) -> bool:
	return building == FISHING_HUT or is_lighthouse(building)


## Faux pour un chantier naval et une cabane de pêcheur : ils restent face à l'eau.
static func can_turn(building: int) -> bool:
	return building not in [SHIPYARD, FISHING_HUT]


## Une scierie et une cabane de pêcheur se choisissent avec les exploitations et s'améliorent
## comme elles.
static func is_exploitation(building: int) -> bool:
	return HARVESTS.has(building)


## Vrai si des porteurs lui apportent des ressources par une route.
static func is_supplied(building: int) -> bool:
	return building == SHIPYARD or building in PRODUCTS or is_barracks(building)


## Camp dont ce bâtiment a l'allure : un bâtiment unique ou une taverne pris gardent celle
## de leur camp.
static func style_of(building: int, faction: int) -> int:
	if building in [TAVERN, SMUGGLERS_POST]:
		return Faction.PIRATE
	return UNIQUE.get(building, faction)


## Tout ce que ce joueur peut construire, avec ce que ses compétences débloquent.
static func of_player(balance: Balance, player_id: int, faction: int) -> Array[int]:
	var buildings: Array[int] = of_faction(faction).filter(
		func(building: int) -> bool: return is_unlocked(balance, player_id, building)
	)
	for building: int in UNLOCKED:
		if (
			building not in buildings and UNIQUE.get(building, faction) == faction
			and is_unlocked(balance, player_id, building)
		):
			buildings.append(building)
	return buildings


static func is_unlocked(balance: Balance, player_id: int, building: int) -> bool:
	return (
		not UNLOCKED.has(building) or balance.skill_bonus(player_id, UNLOCKED[building]) > 0
	)


## Tout ce que ce camp peut construire sans compétence.
static func of_faction(faction: int) -> Array[int]:
	if faction == Faction.ISLANDER:
		return VILLAGE.duplicate()
	var buildings: Array[int] = COMMON.duplicate()
	if faction in TRADERS:
		buildings.append(TRADING_POST)
		buildings.append(LIGHTHOUSE)
	if faction == Faction.PIRATE:
		buildings.append(TAVERN)
	for building: int in UNIQUE:
		if UNIQUE[building] == faction:
			buildings.append(building)
	return buildings
