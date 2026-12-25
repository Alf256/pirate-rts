class_name Wreck
extends RefCounted
## Ce qui reste là où un navire amiral a été détruit. Elle garde ses modules jusqu'à ce
## qu'il revienne les prendre. Une seule par joueur.

var owner_id: int
var position: Vector2
var heading: float
## Type du navire. Visible par tous ceux qui voient l'épave.
var type: int
## Connus du propriétaire seul, comme l'avancement de la fouille, de 0 à 1.
var modules: Array[int] = []
var search_progress: float = 0.0


func to_dict(for_owner: bool) -> Dictionary:
	var data: Dictionary = {
		"owner_id": owner_id, "position": position, "heading": heading, "type": type,
	}
	if for_owner:
		data["modules"] = PackedInt64Array(modules)
		data["search_progress"] = search_progress
	return data


static func from_dict(data: Dictionary) -> Wreck:
	var wreck := Wreck.new()
	wreck.owner_id = data["owner_id"]
	wreck.position = data["position"]
	wreck.heading = data["heading"]
	wreck.type = data["type"]
	wreck.modules.assign(Array(data.get("modules", PackedInt64Array()) as PackedInt64Array))
	wreck.search_progress = data.get("search_progress", 0.0)
	return wreck
