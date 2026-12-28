class_name FarmhouseModels
extends RefCounted
## Modèles des maisons d'exploitation : un par camp et par niveau, de la cabane au manoir.

## À côté d'un gisement.
const HOUSES: Dictionary[int, Array] = {
	Faction.FRENCH: [
		preload("res://assets/models/farmhouse_french_1.glb"),
		preload("res://assets/models/farmhouse_french_2.glb"),
		preload("res://assets/models/farmhouse_french_3.glb"),
		preload("res://assets/models/farmhouse_french_4.glb"),
		preload("res://assets/models/farmhouse_french_5.glb"),
	],
	Faction.SPANISH: [
		preload("res://assets/models/farmhouse_spanish_1.glb"),
		preload("res://assets/models/farmhouse_spanish_2.glb"),
		preload("res://assets/models/farmhouse_spanish_3.glb"),
		preload("res://assets/models/farmhouse_spanish_4.glb"),
		preload("res://assets/models/farmhouse_spanish_5.glb"),
	],
	Faction.PIRATE: [
		preload("res://assets/models/farmhouse_pirate_1.glb"),
		preload("res://assets/models/farmhouse_pirate_2.glb"),
		preload("res://assets/models/farmhouse_pirate_3.glb"),
		preload("res://assets/models/farmhouse_pirate_4.glb"),
		preload("res://assets/models/farmhouse_pirate_5.glb"),
	],
}
## La ferme française, à la place de sa maison (`french_farm.js`).
const FRENCH_FARMS: Array[PackedScene] = [
	preload("res://assets/models/farm_french_1.glb"),
	preload("res://assets/models/farm_french_2.glb"),
	preload("res://assets/models/farm_french_3.glb"),
	preload("res://assets/models/farm_french_4.glb"),
	preload("res://assets/models/farm_french_5.glb"),
]
## À côté d'une carrière. Celle que prend un autre camp reste française.
const INDIGO_WORKS: Array[PackedScene] = [
	preload("res://assets/models/indigo_works_1.glb"),
	preload("res://assets/models/indigo_works_2.glb"),
	preload("res://assets/models/indigo_works_3.glb"),
	preload("res://assets/models/indigo_works_4.glb"),
	preload("res://assets/models/indigo_works_5.glb"),
]
## Derrière la halle d'une scierie, dans le repère de son modèle.
const SAWYERS: Dictionary[int, Array] = {
	Faction.FRENCH: [
		preload("res://assets/models/sawyer_french_1.glb"),
		preload("res://assets/models/sawyer_french_2.glb"),
		preload("res://assets/models/sawyer_french_3.glb"),
		preload("res://assets/models/sawyer_french_4.glb"),
		preload("res://assets/models/sawyer_french_5.glb"),
	],
	Faction.SPANISH: [
		preload("res://assets/models/sawyer_spanish_1.glb"),
		preload("res://assets/models/sawyer_spanish_2.glb"),
		preload("res://assets/models/sawyer_spanish_3.glb"),
		preload("res://assets/models/sawyer_spanish_4.glb"),
		preload("res://assets/models/sawyer_spanish_5.glb"),
	],
	Faction.PIRATE: [
		preload("res://assets/models/sawyer_pirate_1.glb"),
		preload("res://assets/models/sawyer_pirate_2.glb"),
		preload("res://assets/models/sawyer_pirate_3.glb"),
		preload("res://assets/models/sawyer_pirate_4.glb"),
		preload("res://assets/models/sawyer_pirate_5.glb"),
	],
}
## Ce que fait l'exploitation, contre sa maison : grange et charrue, forge et outils, séchoir
## à peaux. Les mêmes pour tous les camps, du plus petit au plus grand.
const CROPS: Array[PackedScene] = [
	preload("res://assets/models/trade_crops_1.glb"),
	preload("res://assets/models/trade_crops_2.glb"),
	preload("res://assets/models/trade_crops_3.glb"),
]
const FORGE: Array[PackedScene] = [
	preload("res://assets/models/trade_forge_1.glb"),
	preload("res://assets/models/trade_forge_2.glb"),
	preload("res://assets/models/trade_forge_3.glb"),
]
const FURS: Array[PackedScene] = [
	preload("res://assets/models/trade_furs_1.glb"),
	preload("res://assets/models/trade_furs_2.glb"),
	preload("res://assets/models/trade_furs_3.glb"),
]
const TRADES: Dictionary[int, Array] = {
	Goods.FOOD: CROPS,
	Goods.SPICES: CROPS,
	Goods.STONE: FORGE,
	Goods.GOLD: FORGE,
	Goods.FURS: FURS,
}
## Moulin à vent d'un champ de nourriture, à chacun de ses niveaux.
const MILLS: Dictionary[int, Array] = {
	Faction.FRENCH: [
		preload("res://assets/models/farm_mill_french_1.glb"),
		preload("res://assets/models/farm_mill_french_2.glb"),
		preload("res://assets/models/farm_mill_french_3.glb"),
		preload("res://assets/models/farm_mill_french_4.glb"),
		preload("res://assets/models/farm_mill_french_5.glb"),
	],
	Faction.SPANISH: [
		preload("res://assets/models/farm_mill_spanish_1.glb"),
		preload("res://assets/models/farm_mill_spanish_2.glb"),
		preload("res://assets/models/farm_mill_spanish_3.glb"),
		preload("res://assets/models/farm_mill_spanish_4.glb"),
		preload("res://assets/models/farm_mill_spanish_5.glb"),
	],
	Faction.PIRATE: [
		preload("res://assets/models/farm_mill_pirate_1.glb"),
		preload("res://assets/models/farm_mill_pirate_2.glb"),
		preload("res://assets/models/farm_mill_pirate_3.glb"),
		preload("res://assets/models/farm_mill_pirate_4.glb"),
		preload("res://assets/models/farm_mill_pirate_5.glb"),
	],
}
## Taille de ces dépendances à chaque niveau de la maison.
const TRADE_SIZES: Array[int] = [0, 0, 1, 2, 2]
## La boulangerie d'un champ français et sa parcelle de blé (`bakeries.js`).
const BAKERIES: Array[PackedScene] = [
	preload("res://assets/models/bakery_1.glb"),
	preload("res://assets/models/bakery_2.glb"),
	preload("res://assets/models/bakery_3.glb"),
	preload("res://assets/models/bakery_4.glb"),
	preload("res://assets/models/bakery_5.glb"),
]
## L'école des mousses de la cabane d'un pêcheur français (`schools.js`).
const SCHOOLS: Array[PackedScene] = [
	preload("res://assets/models/school_1.glb"),
	preload("res://assets/models/school_2.glb"),
	preload("res://assets/models/school_3.glb"),
	preload("res://assets/models/school_4.glb"),
	preload("res://assets/models/school_5.glb"),
]
## La charpenterie fine d'une scierie française (`carpentries.js`).
const CARPENTRIES: Array[PackedScene] = [
	preload("res://assets/models/carpentry_1.glb"),
	preload("res://assets/models/carpentry_2.glb"),
	preload("res://assets/models/carpentry_3.glb"),
	preload("res://assets/models/carpentry_4.glb"),
	preload("res://assets/models/carpentry_5.glb"),
]
## Le poste des coureurs des bois, à côté d'un camp de trappeurs français (`runners.js`).
const RUNNERS: Array[PackedScene] = [
	preload("res://assets/models/runners_1.glb"),
	preload("res://assets/models/runners_2.glb"),
	preload("res://assets/models/runners_3.glb"),
	preload("res://assets/models/runners_4.glb"),
	preload("res://assets/models/runners_5.glb"),
]
## La clôture d'une scierie sans extension (`sawmill_extensions.js`). Ensuite, `FarmFence`.
const SAWMILL_FENCE: PackedScene = preload("res://assets/models/sawmill_fence.glb")
## La scie à eau et la pépinière d'une scierie, dans le repère de celle-ci (`sawmill_extensions.js`).
const WATER_SAWS: Dictionary[int, Array] = {
	Faction.FRENCH: [
		preload("res://assets/models/water_saw_french_1.glb"),
		preload("res://assets/models/water_saw_french_2.glb"),
		preload("res://assets/models/water_saw_french_3.glb"),
		preload("res://assets/models/water_saw_french_4.glb"),
		preload("res://assets/models/water_saw_french_5.glb"),
	],
	Faction.SPANISH: [
		preload("res://assets/models/water_saw_spanish_1.glb"),
		preload("res://assets/models/water_saw_spanish_2.glb"),
		preload("res://assets/models/water_saw_spanish_3.glb"),
		preload("res://assets/models/water_saw_spanish_4.glb"),
		preload("res://assets/models/water_saw_spanish_5.glb"),
	],
	Faction.PIRATE: [
		preload("res://assets/models/water_saw_pirate_1.glb"),
		preload("res://assets/models/water_saw_pirate_2.glb"),
		preload("res://assets/models/water_saw_pirate_3.glb"),
		preload("res://assets/models/water_saw_pirate_4.glb"),
		preload("res://assets/models/water_saw_pirate_5.glb"),
	],
}
const NURSERIES: Dictionary[int, Array] = {
	Faction.FRENCH: [
		preload("res://assets/models/nursery_french_1.glb"),
		preload("res://assets/models/nursery_french_2.glb"),
		preload("res://assets/models/nursery_french_3.glb"),
		preload("res://assets/models/nursery_french_4.glb"),
		preload("res://assets/models/nursery_french_5.glb"),
	],
	Faction.SPANISH: [
		preload("res://assets/models/nursery_spanish_1.glb"),
		preload("res://assets/models/nursery_spanish_2.glb"),
		preload("res://assets/models/nursery_spanish_3.glb"),
		preload("res://assets/models/nursery_spanish_4.glb"),
		preload("res://assets/models/nursery_spanish_5.glb"),
	],
	Faction.PIRATE: [
		preload("res://assets/models/nursery_pirate_1.glb"),
		preload("res://assets/models/nursery_pirate_2.glb"),
		preload("res://assets/models/nursery_pirate_3.glb"),
		preload("res://assets/models/nursery_pirate_4.glb"),
		preload("res://assets/models/nursery_pirate_5.glb"),
	],
}


static func house_scene(faction: int, level: int, goods: int) -> PackedScene:
	if goods == Goods.FOOD and _of(HOUSES, faction) == HOUSES[Faction.FRENCH]:
		return FRENCH_FARMS[level - 1]
	return _of(HOUSES, faction)[level - 1]


static func sawyer_scene(faction: int, level: int) -> PackedScene:
	return _of(SAWYERS, faction)[level - 1]


static func trade_scene(goods: int, level: int) -> PackedScene:
	return TRADES[goods][TRADE_SIZES[level - 1]]


static func indigo_scene(level: int) -> PackedScene:
	return INDIGO_WORKS[level - 1]


## Ce qui se dresse dans la cour d'une exploitation, à côté de sa maison.
static func yard_scene(extension: int, faction: int, level: int) -> PackedScene:
	match extension:
		FarmExtension.MILL:
			return mill_scene(faction, level)
		FarmExtension.BAKERY:
			return bakery_scene(level)
		FarmExtension.RUNNERS:
			return runners_scene(level)
	return indigo_scene(level)


static func bakery_scene(level: int) -> PackedScene:
	return BAKERIES[level - 1]


static func school_scene(level: int) -> PackedScene:
	return SCHOOLS[level - 1]


static func runners_scene(level: int) -> PackedScene:
	return RUNNERS[level - 1]


static func carpentry_scene(level: int) -> PackedScene:
	return CARPENTRIES[level - 1]


static func mill_scene(faction: int, level: int) -> PackedScene:
	return _of(MILLS, faction)[level - 1]


## Un camp que personne ne joue prend l'allure des Français.
static func _of(models: Dictionary[int, Array], faction: int) -> Array:
	return models.get(FactionLook.of(faction), models[Faction.FRENCH])


static func water_saw_scene(faction: int, level: int) -> PackedScene:
	return _of(WATER_SAWS, faction)[level - 1]


static func nursery_scene(faction: int, level: int) -> PackedScene:
	return _of(NURSERIES, faction)[level - 1]
