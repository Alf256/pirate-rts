class_name Deposit
extends RefCounted
## Lieu d'une île où l'on récolte une ressource. Fixe et connu de tous.

## Une valeur de `Goods`.
var goods: int
var position: Vector2


static func create(p_goods: int, p_position: Vector2) -> Deposit:
	var deposit := Deposit.new()
	deposit.goods = p_goods
	deposit.position = p_position
	return deposit
