class_name PortSite
extends RefCounted
## Emplacement libre où fonder un port. Il disparaît une fois le port fondé.

var id: int
## Sur la côte.
var position: Vector2
## Navire et joueur qui fondent ici, ou 0. Tant qu'ils y sont, l'emplacement est
## réservé.
var founding_ship_id: int = 0
var founder_id: int = 0
var founding_time_left: float = 0.0


func is_reserved() -> bool:
	return founding_ship_id != 0


func release() -> void:
	founding_ship_id = 0
	founder_id = 0
	founding_time_left = 0.0


func to_dict() -> Dictionary:
	return {
		"id": id,
		"position": position,
		"founding_ship_id": founding_ship_id,
		"founder_id": founder_id,
		"founding_time_left": founding_time_left,
	}


static func from_dict(data: Dictionary) -> PortSite:
	var site := PortSite.new()
	site.id = data["id"]
	site.position = data["position"]
	site.founding_ship_id = data["founding_ship_id"]
	site.founder_id = data["founder_id"]
	site.founding_time_left = data["founding_time_left"]
	return site
