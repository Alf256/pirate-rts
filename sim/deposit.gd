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
## Les mêmes exploitations, là où un camp a son propre mot.
const NAMED_BY_CAMP: Dictionary[int, Dictionary] = {
	Faction.FRENCH: {Goods.FOOD: "Ferme"},
}

## Ceux-ci se trouvent au pied d'une montagne.
const IN_THE_ROCK: Array[int] = [Goods.STONE, Goods.GOLD]

## Une valeur de `Goods`.
var goods: int
var position: Vector2
## Vers la paroi qui le domine, ou ZERO.
var rock: Vector2 = Vector2.ZERO


static func create(p_goods: int, p_position: Vector2) -> Deposit:
	var deposit := Deposit.new()
	deposit.goods = p_goods
	deposit.position = p_position
	return deposit


## Le nom de l'exploitation, dans les mots de ce camp.
static func title(p_goods: int, faction: int) -> String:
	return NAMED_BY_CAMP.get(faction, {}).get(p_goods, EXPLOITATIONS[p_goods])
