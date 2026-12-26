class_name Flensing
extends RefCounted
## Dépeçage d'une baleine prise, amarrée le long de son baleinier. Visible par tous ceux
## qui voient le navire.

## Un `WhaleBreed`.
var breed: int
## Bord où elle est amarrée.
var is_larboard: bool = false
## Durée totale, puis déjà passée, en secondes.
var time: float
var elapsed: float = 0.0

# Reste chez l'hôte :
## Ce qui n'est pas encore monté à bord, dans l'ordre, et le compte de départ.
var goods: Array[int] = []
var goods_count: int = 0
## Montées à bord, puis perdues faute de place.
var taken: Array[int] = []
var lost_count: int = 0


static func create(balance: Balance, whale: Whale, ship: Ship) -> Flensing:
	var flensing := Flensing.new()
	flensing.breed = whale.breed
	flensing.is_larboard = ship.is_larboard_of(whale.position)
	flensing.time = balance.flensing_time_of(whale)
	flensing.goods = balance.whale_goods(whale)
	flensing.goods_count = flensing.goods.size()
	return flensing


## Part de la baleine qui reste à découper, de 1 à 0.
func left() -> float:
	return clampf(1.0 - elapsed / time, 0.0, 1.0)


func to_dict() -> Dictionary:
	return {"breed": breed, "is_larboard": is_larboard, "time": time, "elapsed": elapsed}


static func from_dict(data: Dictionary) -> Flensing:
	var flensing := Flensing.new()
	flensing.breed = data["breed"]
	flensing.is_larboard = data["is_larboard"]
	flensing.time = data["time"]
	flensing.elapsed = data["elapsed"]
	return flensing
