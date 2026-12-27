class_name ReserveModels
extends RefCounted
## Le grenier ou l'abri où les cargaisons d'une exploitation attendent sa charrette : un par
## camp et par ressource, dans le repère de la maison ou du bâtiment (`reserves.js`).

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


## `building` : la scierie ou la cabane de pêcheur, ou `Building.NONE` pour un gisement. Un camp
## que personne ne joue prend l'allure des Français.
static func scene(faction: int, goods: int, building: int = Building.NONE) -> PackedScene:
	if building == Building.FISHING_HUT:
		return FISH_STORES.get(faction, FISH_STORES[Faction.FRENCH])
	return (STORES.get(faction, STORES[Faction.FRENCH]) as Dictionary)[goods]
