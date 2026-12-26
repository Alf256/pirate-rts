class_name Relic
extends RefCounted
## Relique à rapporter à une mission : voir `RelicSystem`. Une seule par joueur, et connue de
## lui seul.

var owner_id: int
## Là où elle est posée, ou là où marche l'unité qui la porte.
var position: Vector2
## Unité de soldats qui la porte, ou 0.
var carrier_id: int = 0


func to_dict() -> Dictionary:
	return {"owner_id": owner_id, "position": position, "carrier_id": carrier_id}


static func from_dict(data: Dictionary) -> Relic:
	var relic := Relic.new()
	relic.owner_id = data["owner_id"]
	relic.position = data["position"]
	relic.carrier_id = data["carrier_id"]
	return relic
