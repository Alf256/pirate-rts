class_name ReserveModels
extends RefCounted
## Le grenier ou l'abri où les cargaisons d'une exploitation attendent sa charrette : un par
## camp et par ressource, plus grand à chaque niveau, dans le repère de la maison ou du bâtiment
## (`reserves.js`).

const STORES: Dictionary[int, Dictionary] = {
	Faction.FRENCH: {
		Goods.FOOD: preload("res://assets/models/reserve_food_french.glb"),
		Goods.SPICES: preload("res://assets/models/reserve_spices_french.glb"),
		Goods.STONE: preload("res://assets/models/reserve_stone_french.glb"),
		Goods.GOLD: preload("res://assets/models/reserve_gold_french.glb"),
		Goods.FURS: preload("res://assets/models/reserve_furs_french.glb"),
		Goods.WOOD: preload("res://assets/models/reserve_wood_french.glb"),
	},
	Faction.SPANISH: {
		Goods.FOOD: preload("res://assets/models/reserve_food_spanish.glb"),
		Goods.SPICES: preload("res://assets/models/reserve_spices_spanish.glb"),
		Goods.STONE: preload("res://assets/models/reserve_stone_spanish.glb"),
		Goods.GOLD: preload("res://assets/models/reserve_gold_spanish.glb"),
		Goods.FURS: preload("res://assets/models/reserve_furs_spanish.glb"),
		Goods.WOOD: preload("res://assets/models/reserve_wood_spanish.glb"),
	},
	Faction.PIRATE: {
		Goods.FOOD: preload("res://assets/models/reserve_food_pirate.glb"),
		Goods.SPICES: preload("res://assets/models/reserve_spices_pirate.glb"),
		Goods.STONE: preload("res://assets/models/reserve_stone_pirate.glb"),
		Goods.GOLD: preload("res://assets/models/reserve_gold_pirate.glb"),
		Goods.FURS: preload("res://assets/models/reserve_furs_pirate.glb"),
		Goods.WOOD: preload("res://assets/models/reserve_wood_pirate.glb"),
	},
}
## Le poisson ne se range pas dans un grenier.
const FISH_STORES: Dictionary[int, PackedScene] = {
	Faction.FRENCH: preload("res://assets/models/reserve_fish_french.glb"),
	Faction.SPANISH: preload("res://assets/models/reserve_fish_spanish.glb"),
	Faction.PIRATE: preload("res://assets/models/reserve_fish_pirate.glb"),
}


## Le grenier du village, en plus petit.
const GRANARY_SHARE: float = 0.6

## Taille de la réserve à chaque niveau.
const SIZES: Array[float] = [0.68, 0.76, 0.84, 0.92, 1.0]


## Celle de ce niveau, qui grandit sur place.
static func create(
	faction: int, goods: int, level: int, building: int = Building.NONE
) -> Node3D:
	var reserve: Node3D = FactionModels.create(scene(faction, goods, building))
	var box := AABB()
	for part: MeshInstance3D in reserve.find_children("*", "MeshInstance3D", true, false):
		var bounds: AABB = TownLife.within(reserve, part) * part.get_aabb()
		box = bounds if box.size == Vector3.ZERO else box.merge(bounds)
	var foot := Vector3(box.get_center().x, 0.0, box.get_center().z)
	reserve.scale = Vector3.ONE * SIZES[level - 1]
	reserve.position = foot * (1.0 - SIZES[level - 1])
	return reserve


## La réserve d'une exploitation indigène, à l'échelle de la carte.
static func create_granary(level: int) -> Node3D:
	var granary: Node3D = FactionModels.create(FactionModels.VILLAGE[Building.WAREHOUSE])
	granary.scale = Vector3.ONE * ModelScale.BUILDING * GRANARY_SHARE * SIZES[level - 1]
	return granary


## `building` : la scierie ou la cabane de pêcheur, ou `Building.NONE` pour un gisement. Un camp
## que personne ne joue prend l'allure des Français.
static func scene(faction: int, goods: int, building: int = Building.NONE) -> PackedScene:
	var look: int = FactionLook.of(faction)
	if building == Building.FISHING_HUT:
		return FISH_STORES.get(look, FISH_STORES[Faction.FRENCH])
	return (STORES.get(look, STORES[Faction.FRENCH]) as Dictionary)[goods]
