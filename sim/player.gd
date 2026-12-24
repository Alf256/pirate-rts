class_name Player
extends RefCounted

var id: int
var faction: int
## Se modifie uniquement par Match.add_score, qui met les limites à jour.
var score: int = 0
var max_ships: int
var max_ports: int


func to_dict() -> Dictionary:
	return {
		"id": id,
		"faction": faction,
		"score": score,
		"max_ships": max_ships,
		"max_ports": max_ports,
	}


static func from_dict(data: Dictionary) -> Player:
	var player := Player.new()
	player.id = data["id"]
	player.faction = data["faction"]
	player.score = data["score"]
	player.max_ships = data["max_ships"]
	player.max_ports = data["max_ports"]
	return player
