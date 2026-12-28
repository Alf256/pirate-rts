class_name Portraits
extends RefCounted
## Images de la barre de commande : portraits tirés des planches de `docs/style`, et
## actions photographiées d'après leurs modèles.

const SHIPS: Dictionary[int, Texture2D] = {
	Faction.ENGLISH: preload("res://assets/hud/portraits/ship_english.jpg"),
	Faction.FRENCH: preload("res://assets/hud/portraits/ship_french.jpg"),
	Faction.SPANISH: preload("res://assets/hud/portraits/ship_spanish.jpg"),
	Faction.PIRATE: preload("res://assets/hud/portraits/ship_pirate.jpg"),
	Faction.ISLANDER: preload("res://assets/hud/portraits/ship_islander.jpg"),
}
## Photos des modèles : petits navires et grandes classes, aux couleurs de chaque camp.
const SHIP_MODELS: Dictionary[int, Dictionary] = {
	ShipModels.Look.FRIGATE: {
		Faction.ENGLISH: preload("res://assets/hud/ships/frigate_english.png"),
		Faction.FRENCH: preload("res://assets/hud/ships/frigate_french.png"),
		Faction.SPANISH: preload("res://assets/hud/ships/frigate_spanish.png"),
		Faction.PIRATE: preload("res://assets/hud/ships/frigate_pirate.png"),
	},
	ShipModels.Look.GALLEON: {
		Faction.ENGLISH: preload("res://assets/hud/ships/galleon_english.png"),
		Faction.FRENCH: preload("res://assets/hud/ships/galleon_french.png"),
		Faction.SPANISH: preload("res://assets/hud/ships/galleon_spanish.png"),
		Faction.PIRATE: preload("res://assets/hud/ships/galleon_pirate.png"),
	},
	ShipModels.Look.SHIP_OF_THE_LINE: {
		Faction.ENGLISH: preload("res://assets/hud/ships/ship_of_the_line_english.png"),
		Faction.FRENCH: preload("res://assets/hud/ships/ship_of_the_line_french.png"),
		Faction.SPANISH: preload("res://assets/hud/ships/ship_of_the_line_spanish.png"),
		Faction.PIRATE: preload("res://assets/hud/ships/ship_of_the_line_pirate.png"),
	},
	ShipModels.Look.WHALER: {
		Faction.ENGLISH: preload("res://assets/hud/ships/whaler_english.png"),
		Faction.FRENCH: preload("res://assets/hud/ships/whaler_french.png"),
		Faction.SPANISH: preload("res://assets/hud/ships/whaler_spanish.png"),
		Faction.PIRATE: preload("res://assets/hud/ships/whaler_pirate.png"),
	},
	ShipModels.Look.SCHOONER: {
		Faction.FRENCH: preload("res://assets/hud/ships/schooner_french.png"),
		Faction.PIRATE: preload("res://assets/hud/ships/schooner_pirate.png"),
	},
	ShipModels.Look.PATACHE: {
		Faction.SPANISH: preload("res://assets/hud/ships/patache_spanish.png"),
		Faction.PIRATE: preload("res://assets/hud/ships/patache_pirate.png"),
	},
	ShipModels.Look.XEBEC: {
		Faction.PIRATE: preload("res://assets/hud/ships/xebec_pirate.png"),
	},
	ShipModels.Look.FISHING_BOAT: {
		Faction.ENGLISH: preload("res://assets/hud/ships/fishing_boat_english.png"),
		Faction.FRENCH: preload("res://assets/hud/ships/fishing_boat_french.png"),
		Faction.SPANISH: preload("res://assets/hud/ships/fishing_boat_spanish.png"),
	},
	ShipModels.Look.PIRAGUA: {
		Faction.PIRATE: preload("res://assets/hud/ships/fishing_boat_pirate.png"),
	},
	ShipModels.Look.OUTRIGGER: {
		Faction.ISLANDER: preload("res://assets/hud/ships/outrigger_islander.png"),
	},
	ShipModels.Look.FISHING_CANOE: {
		Faction.ISLANDER: preload("res://assets/hud/ships/fishing_canoe_islander.png"),
	},
	ShipModels.Look.AVISO: {
		Faction.ENGLISH: preload("res://assets/hud/ships/aviso_english.png"),
	},
}
const PORTS: Dictionary[int, Texture2D] = {
	Faction.ENGLISH: preload("res://assets/hud/portraits/port_english.jpg"),
	Faction.FRENCH: preload("res://assets/hud/portraits/port_french.jpg"),
	Faction.SPANISH: preload("res://assets/hud/portraits/port_spanish.jpg"),
	Faction.PIRATE: preload("res://assets/hud/portraits/port_pirate.jpg"),
	Faction.ISLANDER: preload("res://assets/hud/portraits/port_islander.jpg"),
}
const SOLDIERS: Dictionary[int, Texture2D] = {
	Faction.ENGLISH: preload("res://assets/hud/portraits/soldiers_english.jpg"),
	Faction.FRENCH: preload("res://assets/hud/portraits/soldiers_french.jpg"),
	Faction.SPANISH: preload("res://assets/hud/portraits/soldiers_spanish.jpg"),
	Faction.PIRATE: preload("res://assets/hud/portraits/soldiers_pirate.jpg"),
	Faction.ISLANDER: preload("res://assets/hud/portraits/parrot_warrior.jpg"),
}
## Donner un ouistiti à une exploitation des Indigènes, ou le lui retirer.
const MARMOSET_ADDED: Texture2D = preload("res://assets/hud/actions/marmoset_added_islander.png")
const MARMOSET_RECALLED: Texture2D = preload("res://assets/hud/actions/marmoset_recalled_islander.png")
## Unités spéciales, d'après leur arme.
const SPECIALISTS: Dictionary[int, Texture2D] = {
	SoldiersWeapon.CANNON: preload("res://assets/hud/portraits/gunners.jpg"),
	SoldiersWeapon.PIKE: preload("res://assets/hud/portraits/pikemen.jpg"),
	SoldiersWeapon.POWDER_BARREL: preload("res://assets/hud/portraits/bombers.jpg"),
	SoldiersWeapon.MARMOSETS: preload("res://assets/hud/portraits/marmoset_trainer.jpg"),
}
## Bâtiments indigènes, comme dans `FactionModels.VILLAGE`.
const VILLAGE: Dictionary[int, Texture2D] = {
	Building.WAREHOUSE: preload("res://assets/hud/actions/warehouse_islander.png"),
	Building.FISHING_HUT: preload("res://assets/hud/actions/fishing_village_islander.png"),
	Building.SAWMILL: preload("res://assets/hud/actions/loggers_camp_islander.png"),
}
const VILLAGE_CAMPS: Dictionary[int, Texture2D] = {
	Goods.FOOD: preload("res://assets/hud/actions/gatherers_camp_islander.png"),
	Goods.FURS: preload("res://assets/hud/actions/training_camp_islander.png"),
	Goods.STONE: preload("res://assets/hud/actions/quarry_islander.png"),
}
const BUILDINGS: Dictionary[int, Dictionary] = {
	Building.WAREHOUSE: {
		Faction.ENGLISH: preload("res://assets/hud/actions/warehouse_english.png"),
		Faction.FRENCH: preload("res://assets/hud/actions/warehouse_french.png"),
		Faction.SPANISH: preload("res://assets/hud/actions/warehouse_spanish.png"),
		Faction.PIRATE: preload("res://assets/hud/actions/warehouse_pirate.png"),
	},
	Building.SHIPYARD: {
		Faction.ENGLISH: preload("res://assets/hud/actions/shipyard_english.png"),
		Faction.FRENCH: preload("res://assets/hud/actions/shipyard_french.png"),
		Faction.SPANISH: preload("res://assets/hud/actions/shipyard_spanish.png"),
		Faction.PIRATE: preload("res://assets/hud/actions/shipyard_pirate.png"),
	},
	Building.TOWER: {
		Faction.ENGLISH: preload("res://assets/hud/actions/tower_english.png"),
		Faction.FRENCH: preload("res://assets/hud/actions/tower_french.png"),
		Faction.SPANISH: preload("res://assets/hud/actions/tower_spanish.png"),
		Faction.PIRATE: preload("res://assets/hud/actions/tower_pirate.png"),
	},
	Building.HOUSE: {
		Faction.ENGLISH: preload("res://assets/hud/actions/house_english.png"),
		Faction.FRENCH: preload("res://assets/hud/actions/house_french.png"),
		Faction.SPANISH: preload("res://assets/hud/actions/house_spanish.png"),
		Faction.PIRATE: preload("res://assets/hud/actions/house_pirate.png"),
	},
	Building.DISTILLERY: {
		Faction.ENGLISH: preload("res://assets/hud/actions/distillery_english.png"),
		Faction.FRENCH: preload("res://assets/hud/actions/distillery_french.png"),
		Faction.SPANISH: preload("res://assets/hud/actions/distillery_spanish.png"),
		Faction.PIRATE: preload("res://assets/hud/actions/distillery_pirate.png"),
	},
	Building.CLOTH_WORKSHOP: {
		Faction.ENGLISH: preload("res://assets/hud/actions/cloth_workshop_english.png"),
		Faction.FRENCH: preload("res://assets/hud/actions/cloth_workshop_french.png"),
		Faction.SPANISH: preload("res://assets/hud/actions/cloth_workshop_spanish.png"),
		Faction.PIRATE: preload("res://assets/hud/actions/cloth_workshop_pirate.png"),
	},
	Building.POWDER_MILL: {
		Faction.ENGLISH: preload("res://assets/hud/actions/powder_mill_english.png"),
		Faction.FRENCH: preload("res://assets/hud/actions/powder_mill_french.png"),
		Faction.SPANISH: preload("res://assets/hud/actions/powder_mill_spanish.png"),
		Faction.PIRATE: preload("res://assets/hud/actions/powder_mill_pirate.png"),
	},
	Building.TRADING_POST: {
		Faction.ENGLISH: preload("res://assets/hud/actions/trading_post_english.png"),
		Faction.FRENCH: preload("res://assets/hud/actions/trading_post_french.png"),
		Faction.SPANISH: preload("res://assets/hud/actions/trading_post_spanish.png"),
		Faction.PIRATE: preload("res://assets/hud/actions/trading_post_pirate.png"),
	},
	Building.FUR_HOUSE: {
		Faction.FRENCH: preload("res://assets/hud/actions/fur_house_french.png"),
	},
	Building.MISSION: {
		Faction.SPANISH: preload("res://assets/hud/actions/mission_spanish.png"),
	},
	Building.TAVERN: {
		Faction.PIRATE: preload("res://assets/hud/actions/tavern_pirate.png"),
	},
	Building.ROYAL_ARSENAL: {
		Faction.FRENCH: preload("res://assets/hud/actions/royal_arsenal_french.png"),
	},
	Building.MINT: {
		Faction.SPANISH: preload("res://assets/hud/actions/mint_spanish.png"),
	},
	Building.SMUGGLERS_POST: {
		Faction.PIRATE: preload("res://assets/hud/actions/trading_post_pirate.png"),
	},
	Building.WRECKERS_LIGHT: {
		Faction.PIRATE: preload("res://assets/hud/actions/wreckers_light_pirate.png"),
	},
	Building.LIGHTHOUSE: {
		Faction.ENGLISH: preload("res://assets/hud/actions/lighthouse_english.png"),
		Faction.FRENCH: preload("res://assets/hud/actions/lighthouse_french.png"),
		Faction.SPANISH: preload("res://assets/hud/actions/lighthouse_spanish.png"),
		Faction.PIRATE: preload("res://assets/hud/actions/wreckers_light_pirate.png"),
	},
	Building.SAWMILL: {
		Faction.ENGLISH: preload("res://assets/hud/actions/sawmill_english.png"),
		Faction.FRENCH: preload("res://assets/hud/actions/sawmill_french.png"),
		Faction.SPANISH: preload("res://assets/hud/actions/sawmill_spanish.png"),
		Faction.PIRATE: preload("res://assets/hud/actions/sawmill_pirate.png"),
	},
	Building.FISHING_HUT: {
		Faction.ENGLISH: preload("res://assets/hud/actions/fishing_hut_french.png"),
		Faction.FRENCH: preload("res://assets/hud/actions/fishing_hut_french.png"),
		Faction.SPANISH: preload("res://assets/hud/actions/fishing_hut_spanish.png"),
		Faction.PIRATE: preload("res://assets/hud/actions/fishing_hut_pirate.png"),
	},
	Building.FORT: {
		Faction.ENGLISH: preload("res://assets/hud/actions/fort_english.png"),
		Faction.FRENCH: preload("res://assets/hud/actions/fort_french.png"),
		Faction.SPANISH: preload("res://assets/hud/actions/fort_spanish.png"),
		Faction.PIRATE: preload("res://assets/hud/actions/fort_pirate.png"),
	},
}

## Ce que l'on bâtit sur chaque gisement. `exploitation` rend celui d'un camp.
const EXPLOITATIONS: Dictionary[int, Texture2D] = {
	Goods.FOOD: preload("res://assets/hud/actions/field.png"),
	Goods.STONE: preload("res://assets/hud/actions/quarry.png"),
	Goods.SPICES: preload("res://assets/hud/actions/plantation.png"),
	Goods.FURS: preload("res://assets/hud/actions/trappers.png"),
	Goods.GOLD: preload("res://assets/hud/actions/mine.png"),
}
const FRENCH_FARM: Texture2D = preload("res://assets/hud/actions/farm_french.png")

## Les extensions d'une exploitation : le moulin, le grenier d'un champ, la réserve des autres.
const MILLS: Dictionary[int, Texture2D] = {
	Faction.FRENCH: preload("res://assets/hud/actions/mill_french.png"),
	Faction.SPANISH: preload("res://assets/hud/actions/mill_spanish.png"),
	Faction.PIRATE: preload("res://assets/hud/actions/mill_pirate.png"),
}
const BAKERY: Texture2D = preload("res://assets/hud/actions/bakery_french.png")
const SCHOOL: Texture2D = preload("res://assets/hud/actions/school_french.png")
const CARPENTRY: Texture2D = preload("res://assets/hud/actions/carpentry_french.png")
const RUNNERS: Texture2D = preload("res://assets/hud/actions/runners_french.png")
const GRANARIES: Dictionary[int, Texture2D] = {
	Faction.FRENCH: preload("res://assets/hud/actions/granary_french.png"),
	Faction.SPANISH: preload("res://assets/hud/actions/granary_spanish.png"),
	Faction.PIRATE: preload("res://assets/hud/actions/granary_pirate.png"),
}
const INDIGO_WORKS: Texture2D = preload("res://assets/hud/actions/indigo_works_french.png")
const WATER_SAWS: Dictionary[int, Texture2D] = {
	Faction.FRENCH: preload("res://assets/hud/actions/water_saw_french.png"),
	Faction.SPANISH: preload("res://assets/hud/actions/water_saw_spanish.png"),
	Faction.PIRATE: preload("res://assets/hud/actions/water_saw_pirate.png"),
}
const NURSERIES: Dictionary[int, Texture2D] = {
	Faction.FRENCH: preload("res://assets/hud/actions/nursery_french.png"),
	Faction.SPANISH: preload("res://assets/hud/actions/nursery_spanish.png"),
	Faction.PIRATE: preload("res://assets/hud/actions/nursery_pirate.png"),
}
const RESERVES: Dictionary[int, Texture2D] = {
	Faction.FRENCH: preload("res://assets/hud/actions/reserve_french.png"),
	Faction.SPANISH: preload("res://assets/hud/actions/reserve_spanish.png"),
	Faction.PIRATE: preload("res://assets/hud/actions/reserve_pirate.png"),
}


## Un navire amiral a le portrait de son type, même capturé ; les autres, la photo de leur modèle.
static func ship(type: int, faction: int, ship_class: int = ShipClass.NONE) -> Texture2D:
	if ship_class != ShipClass.NONE:
		var images: Dictionary = SHIP_MODELS[ShipModels.look_of(type, faction, ship_class)]
		if images.has(Faction.ISLANDER):
			# Une pirogue ne change pas de couleurs, même prise.
			return images[Faction.ISLANDER]
		return images[FactionLook.of(faction)]
	if type == ShipType.PIROGUE:
		return SHIPS[Faction.ISLANDER]
	if type == ShipType.of_faction(faction):
		return SHIPS[faction]
	return SHIPS[Faction.SPANISH if type == ShipType.GALLEON else Faction.FRENCH]


static func building(kind: int, faction: int) -> Texture2D:
	if faction == Faction.ISLANDER and VILLAGE.has(kind):
		return VILLAGE[kind]
	return BUILDINGS[kind][FactionLook.of(Building.style_of(kind, faction))]


static func exploitation(goods: int, faction: int) -> Texture2D:
	if faction == Faction.ISLANDER and VILLAGE_CAMPS.has(goods):
		return VILLAGE_CAMPS[goods]
	if faction == Faction.FRENCH and goods == Goods.FOOD:
		return FRENCH_FARM
	return EXPLOITATIONS[goods]


## `is_field` : le grenier d'un champ de nourriture, ou la réserve d'une autre exploitation.
static func extension(kind: int, faction: int, is_field: bool) -> Texture2D:
	var images: Dictionary[int, Texture2D] = GRANARIES if is_field else RESERVES
	if kind == FarmExtension.INDIGO_WORKS:
		return INDIGO_WORKS
	if kind == FarmExtension.BAKERY:
		return BAKERY
	if kind == FarmExtension.SCHOOL:
		return SCHOOL
	if kind == FarmExtension.CARPENTRY:
		return CARPENTRY
	if kind == FarmExtension.RUNNERS:
		return RUNNERS
	match kind:
		FarmExtension.MILL:
			images = MILLS
		FarmExtension.WATER_SAW:
			images = WATER_SAWS
		FarmExtension.NURSERY:
			images = NURSERIES
	return images.get(FactionLook.of(faction), images[Faction.FRENCH])
