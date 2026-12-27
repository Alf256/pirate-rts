class_name Derelict
extends RefCounted
## Navire abandonné en mer depuis longtemps, à explorer. Rien à voir avec `Wreck`, l'épave d'un
## navire amiral.

## Ce que l'on peut y trouver.
const FINDS: Array[int] = [Goods.WOOD, Goods.STONE, Goods.FOOD, Goods.GOLD, Goods.SPICES]

var id: int
var position: Vector2
var heading: float
## Avancement de l'exploration, de 0 à 1. Connu du seul joueur qui l'explore.
var progress: float = 0.0

# Reste chez l'hôte :
var contents: Array[int] = []
## Navire qui l'explore, ou 0.
var explorer_id: int = 0


func to_dict(for_explorer: bool) -> Dictionary:
	var data: Dictionary = {"id": id, "position": position, "heading": heading}
	if for_explorer:
		data["progress"] = progress
	return data


static func from_dict(data: Dictionary) -> Derelict:
	var derelict := Derelict.new()
	derelict.id = data["id"]
	derelict.position = data["position"]
	derelict.heading = data["heading"]
	derelict.progress = data.get("progress", 0.0)
	return derelict
