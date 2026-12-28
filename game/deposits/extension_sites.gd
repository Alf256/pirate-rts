class_name ExtensionSites
extends RefCounted
## Le chantier de chaque extension d'une exploitation (`FarmExtension`), à la place et dans le
## repère de l'extension finie, aux quatre stades de `ConstructionStage` (`extension_sites.js`).

const MILLS: Dictionary[int, PackedScene] = {
	Faction.FRENCH: preload("res://assets/models/site_farm_mill_french.glb"),
	Faction.SPANISH: preload("res://assets/models/site_farm_mill_spanish.glb"),
	Faction.PIRATE: preload("res://assets/models/site_farm_mill_pirate.glb"),
}
const BAKERY: PackedScene = preload("res://assets/models/site_bakery.glb")
const WATER_SAWS: Dictionary[int, PackedScene] = {
	Faction.FRENCH: preload("res://assets/models/site_water_saw_french.glb"),
	Faction.SPANISH: preload("res://assets/models/site_water_saw_spanish.glb"),
	Faction.PIRATE: preload("res://assets/models/site_water_saw_pirate.glb"),
}
const NURSERIES: Dictionary[int, PackedScene] = {
	Faction.FRENCH: preload("res://assets/models/site_nursery_french.glb"),
	Faction.SPANISH: preload("res://assets/models/site_nursery_spanish.glb"),
	Faction.PIRATE: preload("res://assets/models/site_nursery_pirate.glb"),
}
const INDIGO_WORKS: PackedScene = preload("res://assets/models/site_indigo_works.glb")
const SCHOOL: PackedScene = preload("res://assets/models/site_school.glb")
const CARPENTRY: PackedScene = preload("res://assets/models/site_carpentry.glb")
const RUNNERS: PackedScene = preload("res://assets/models/site_runners.glb")
## Dans la cour d'une maison, sauf ces trois-là.
const YARD_RESERVES: Dictionary[int, PackedScene] = {
	Faction.FRENCH: preload("res://assets/models/site_reserve_yard_french.glb"),
	Faction.SPANISH: preload("res://assets/models/site_reserve_yard_spanish.glb"),
	Faction.PIRATE: preload("res://assets/models/site_reserve_yard_pirate.glb"),
}
const GRANARIES: Dictionary[int, PackedScene] = {
	Faction.FRENCH: preload("res://assets/models/site_reserve_food_french.glb"),
	Faction.SPANISH: preload("res://assets/models/site_reserve_food_spanish.glb"),
	Faction.PIRATE: preload("res://assets/models/site_reserve_food_pirate.glb"),
}
const WOOD_RESERVES: Dictionary[int, PackedScene] = {
	Faction.FRENCH: preload("res://assets/models/site_reserve_wood_french.glb"),
	Faction.SPANISH: preload("res://assets/models/site_reserve_wood_spanish.glb"),
	Faction.PIRATE: preload("res://assets/models/site_reserve_wood_pirate.glb"),
}
const FISH_RESERVES: Dictionary[int, PackedScene] = {
	Faction.FRENCH: preload("res://assets/models/site_reserve_fish_french.glb"),
	Faction.SPANISH: preload("res://assets/models/site_reserve_fish_spanish.glb"),
	Faction.PIRATE: preload("res://assets/models/site_reserve_fish_pirate.glb"),
}


## `building` : la scierie ou la cabane de pêcheur, ou `Building.NONE` pour un gisement. `level` :
## taille de la réserve.
static func create(
	extension: int, faction: int, goods: int, building: int = Building.NONE, level: int = 1
) -> Node3D:
	var site: Node3D = FactionModels.create(scene(extension, faction, goods, building))
	if extension == FarmExtension.RESERVE:
		ReserveModels.fit(site, faction, goods, level, building)
	return site


## Un camp que personne ne joue prend l'allure des Français.
static func scene(
	extension: int, faction: int, goods: int, building: int = Building.NONE
) -> PackedScene:
	var models: Dictionary[int, PackedScene]
	match extension:
		FarmExtension.INDIGO_WORKS:
			return INDIGO_WORKS
		FarmExtension.MILL:
			models = MILLS
		FarmExtension.BAKERY:
			return BAKERY
		FarmExtension.SCHOOL:
			return SCHOOL
		FarmExtension.CARPENTRY:
			return CARPENTRY
		FarmExtension.RUNNERS:
			return RUNNERS
		FarmExtension.WATER_SAW:
			models = WATER_SAWS
		FarmExtension.NURSERY:
			models = NURSERIES
		_:
			models = _reserves(goods, building)
	return models.get(FactionLook.of(faction), models[Faction.FRENCH])


static func _reserves(goods: int, building: int) -> Dictionary[int, PackedScene]:
	if building == Building.FISHING_HUT:
		return FISH_RESERVES
	return {Goods.FOOD: GRANARIES, Goods.WOOD: WOOD_RESERVES}.get(goods, YARD_RESERVES)
