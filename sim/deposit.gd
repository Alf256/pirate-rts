class_name Deposit
extends RefCounted
## Lieu d'une île où l'on récolte une ressource. Fixe et connu de tous. Sauvage au
## départ : le port y bâtit une exploitation avant de récolter.

## Ce que l'on bâtit pour chaque ressource.
const EXPLOITATIONS: Dictionary[int, String] = {
	Goods.FOOD: "Champ",
	Goods.STONE: "Carrière",
	Goods.GOLD: "Mine",
	Goods.FURS: "Camp de trappeurs",
	Goods.SPICES: "Plantation",
}

const VILLAGE_CAMPS: Dictionary[int, String] = {
	Goods.FOOD: "Camp des cueilleurs", Goods.FURS: "Camp de dressage",
}

## Ceux-ci se trouvent au pied d'une montagne.
const IN_THE_ROCK: Array[int] = [Goods.STONE, Goods.GOLD]

## Une valeur de `Goods`.
var goods: int
var position: Vector2
## Vers la paroi qui le domine, ou ZERO.
var rock: Vector2 = Vector2.ZERO


## Le nom de l'exploitation de cette ressource dans ce camp.
static func exploitation(p_goods: int, faction: int) -> String:
	if faction == Faction.ISLANDER and VILLAGE_CAMPS.has(p_goods):
		return VILLAGE_CAMPS[p_goods]
	return EXPLOITATIONS[p_goods]


## Les Indigènes ne chassent pas : sur un gisement de gibier, ils dressent des ouistitis.
static func is_training_camp(p_goods: int, faction: int) -> bool:
	return faction == Faction.ISLANDER and p_goods == Goods.FURS


## Vrai si ce camp peut bâtir sur un gisement de cette ressource.
static func can_open(p_goods: int, faction: int) -> bool:
	return Goods.can_harvest(faction, p_goods) or is_training_camp(p_goods, faction)


static func create(p_goods: int, p_position: Vector2) -> Deposit:
	var deposit := Deposit.new()
	deposit.goods = p_goods
	deposit.position = p_position
	return deposit
