class_name DepositLayouts
extends RefCounted
## Les dispositions de chaque exploitation, pour que deux champs ne se ressemblent pas. Laquelle
## échoit à un gisement ne dépend que de la carte : tous les joueurs voient la même.

const MODELS: Dictionary[int, Array] = {
	Goods.FOOD: [
		preload("res://assets/models/field.glb"),
		preload("res://assets/models/field_barn.glb"),
		preload("res://assets/models/field_parcels.glb"),
	],
	Goods.STONE: [
		preload("res://assets/models/quarry_built.glb"),
		preload("res://assets/models/quarry_mirrored.glb"),
	],
	Goods.SPICES: [
		preload("res://assets/models/plantation.glb"),
		preload("res://assets/models/plantation_dryer.glb"),
		preload("res://assets/models/plantation_parcels.glb"),
	],
	Goods.GOLD: [
		preload("res://assets/v3/models/gold_built.glb"),
		preload("res://assets/models/gold_sluice.tscn"),
	],
	Goods.FURS: [
		preload("res://assets/v3/models/furs_built.glb"),
		preload("res://assets/models/furs_huts.glb"),
		preload("res://assets/models/furs_cabin.glb"),
	],
}
## Où ses ouvriers travaillent dans chacune, devant la roche, qui les cacherait. Dans un champ,
## ils suivent les rangs (`CropHarvest`).
const WORK_SPOTS: Dictionary[int, Array] = {
	Goods.STONE: [Vector2(3.4, -1.5), Vector2(-3.4, -1.5)],
	Goods.GOLD: [Vector2(3.4, 1.0), Vector2(-3.4, 1.0)],
	Goods.FURS: [Vector2(0.6, 3.2), Vector2(0.6, 3.2), Vector2(0.6, 3.2)],
}


## Rang de la disposition de ce gisement. Elles sont battues comme des cartes : une même disposition
## ne revient qu'une fois les autres de cette ressource posées.
static func of(map: SeaMap, deposit: Deposit) -> int:
	var alike: Array[Deposit] = map.deposits.filter(
		func(other: Deposit) -> bool: return other.goods == deposit.goods
	)
	var count: int = MODELS[deposit.goods].size()
	var rank: int = alike.find(deposit)
	var dice := RandomNumberGenerator.new()
	dice.seed = hash([deposit.goods, rank / count, alike[0].position.round()])
	var order: Array = range(count)
	for index: int in range(count - 1, 0, -1):
		var other: int = dice.randi_range(0, index)
		var kept: int = order[index]
		order[index] = order[other]
		order[other] = kept
	return order[rank % count]
