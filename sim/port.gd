class_name Port
extends RefCounted

var id: int
var owner_id: int
## Sur la côte : un navire s'arrête au large, à portée de chargement.
var position: Vector2
## Connue du propriétaire seul. Le niveau, à partir de 1, est visible par tous.
var experience: int = 0
var level: int = 1
## Cargaisons en attente.
var stockpile: int = 0
## Secondes avant la prochaine cargaison. Ne bouge pas quand rien n'est produit.
var production_time_left: float = 0.0
## Secondes avant la fin du navire en construction, ou 0.
var build_time_left: float = 0.0

## Recharge restante des canons, en secondes. Reste chez l'hôte.
var cannon_reload: float = 0.0


func is_building() -> bool:
	return build_time_left > 0.0


func gain_experience(balance: Balance) -> void:
	experience += 1
	level = Balance.level_for(experience, balance.port_level_experience)


## Un adversaire voit le port et son niveau, pas son stock ni sa construction.
func to_dict(for_owner: bool) -> Dictionary:
	var data: Dictionary = {
		"id": id, "owner_id": owner_id, "position": position, "level": level
	}
	if for_owner:
		data["experience"] = experience
		data["stockpile"] = stockpile
		data["production_time_left"] = production_time_left
		data["build_time_left"] = build_time_left
	return data


static func from_dict(data: Dictionary) -> Port:
	var port := Port.new()
	port.id = data["id"]
	port.owner_id = data["owner_id"]
	port.position = data["position"]
	port.level = data["level"]
	port.experience = data.get("experience", 0)
	port.stockpile = data.get("stockpile", 0)
	port.production_time_left = data.get("production_time_left", 0.0)
	port.build_time_left = data.get("build_time_left", 0.0)
	return port
