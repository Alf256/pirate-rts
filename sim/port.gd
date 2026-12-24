class_name Port
extends RefCounted

var id: int
var owner_id: int
## Sur la côte : un navire s'arrête au large, à portée de chargement.
var position: Vector2
## Cargaisons en attente.
var stockpile: int = 0
## Secondes avant la prochaine cargaison. Ne bouge pas quand rien n'est produit.
var production_time_left: float = 0.0


## Un adversaire voit le port, pas son stock.
func to_dict(for_owner: bool) -> Dictionary:
	var data: Dictionary = {"id": id, "owner_id": owner_id, "position": position}
	if for_owner:
		data["stockpile"] = stockpile
		data["production_time_left"] = production_time_left
	return data


static func from_dict(data: Dictionary) -> Port:
	var port := Port.new()
	port.id = data["id"]
	port.owner_id = data["owner_id"]
	port.position = data["position"]
	port.stockpile = data.get("stockpile", 0)
	port.production_time_left = data.get("production_time_left", 0.0)
	return port
