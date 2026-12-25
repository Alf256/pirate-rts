class_name Deposit
extends RefCounted
## Lieu d'une île où l'on récolte une ressource. Fixe et connu de tous. Sauvage au
## départ : les colons y bâtissent une exploitation avant de récolter.

## Ce que les colons bâtissent pour chaque ressource.
const EXPLOITATIONS: Dictionary[int, String] = {
	Goods.FOOD: "Champ",
	Goods.STONE: "Carrière",
	Goods.GOLD: "Mine",
	Goods.FURS: "Camp de trappeurs",
	Goods.SPICES: "Plantation",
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
