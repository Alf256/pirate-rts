class_name Soldiers
extends RefCounted
## Groupe de soldats, qui agit comme une seule unité. Chaque camp n'en a qu'une sorte.
## Il marche sur les îles et prend un navire pour passer de l'une à l'autre.

const NAMES: Dictionary[int, String] = {
	Faction.ENGLISH: "Fusiliers",
	Faction.FRENCH: "Mousquetaires",
	Faction.SPANISH: "Conquistadors",
	Faction.PIRATE: "Boucaniers",
}

var id: int
var owner_id: int
## À bord, celle du navire.
var position: Vector2
## Soldats encore en vie. Visible par tous.
var count: int
## Navire qui les porte, ou 0 à terre. Visible par tous ceux qui voient ce navire.
var ship_id: int = 0
## Là où ils vont. Connue du propriétaire seul.
var has_destination: bool = false
var destination: Vector2
## Navire où embarquer à l'arrivée, ou 0. Connu du propriétaire seul.
var boarding_ship_id: int = 0

# Reste chez l'hôte :
## Étapes restantes, et obstacles connus quand elles ont été calculées.
var route: Array[Vector2] = []
var known_obstacles: PackedVector3Array = []


func is_aboard() -> bool:
	return ship_id != 0


func stop() -> void:
	has_destination = false
	boarding_ship_id = 0
	route.clear()


## « 6 mousquetaires »
static func describe(p_count: int, faction: int) -> String:
	var name: String = NAMES[faction].to_lower()
	return "%d %s" % [p_count, name if p_count > 1 else name.trim_suffix("s")]


## Un adversaire ne sait pas où ils vont.
func to_dict(for_owner: bool) -> Dictionary:
	var data: Dictionary = {
		"id": id, "owner_id": owner_id, "position": position, "count": count,
		"ship_id": ship_id,
	}
	if for_owner and has_destination:
		data["destination"] = destination
		data["boarding_ship_id"] = boarding_ship_id
	return data


static func from_dict(data: Dictionary) -> Soldiers:
	var soldiers := Soldiers.new()
	soldiers.id = data["id"]
	soldiers.owner_id = data["owner_id"]
	soldiers.position = data["position"]
	soldiers.count = data["count"]
	soldiers.ship_id = data["ship_id"]
	soldiers.has_destination = data.has("destination")
	if soldiers.has_destination:
		soldiers.destination = data["destination"]
	soldiers.boarding_ship_id = data.get("boarding_ship_id", 0)
	return soldiers
