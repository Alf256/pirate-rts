class_name FishShoal
extends RefCounted
## Banc de poissons près d'une côte. Il tourne lentement autour de sa place, remonte et
## replonge : on ne le pêche qu'en surface.

const TRIES: int = 4000
const EDGE_MARGIN: float = 45.0
const SEED: int = 5

var id: int
var home: Vector2
var position: Vector2
var is_under: bool = false
## Avant de plonger ou de remonter, en secondes. Reste chez l'hôte.
var phase_left: float = 0.0


## Leurs places : un banc près de chaque port de la carte d'abord, puis le long des côtes.
## Elles ne dépendent que de la carte.
static func places_of(balance: Balance, map: SeaMap) -> PackedVector2Array:
	var places: PackedVector2Array = []
	if map.islands.is_empty():
		return places
	var random := RandomNumberGenerator.new()
	random.seed = SEED
	for port: Vector2 in map.all_ports():
		var is_served: bool = false
		for place: Vector2 in places:
			is_served = is_served or place.distance_to(port) <= balance.shoal_port_reach
		for _try: int in TRIES if not is_served else 0:
			var place: Vector2 = port + Vector2.from_angle(random.randf() * TAU) * (
				random.randf_range(balance.shoal_nearest, balance.shoal_port_reach)
			)
			if _suits(balance, map, place, places, 0.0):
				places.append(place)
				break
	var area: Rect2 = map.bounds.grow(-EDGE_MARGIN)
	for _try: int in TRIES:
		if places.size() >= balance.shoals:
			break
		var place: Vector2 = area.position + Vector2(random.randf(), random.randf()) * area.size
		if _suits(balance, map, place, places, balance.shoal_spacing):
			places.append(place)
	return places


static func _suits(
	balance: Balance, map: SeaMap, place: Vector2, others: PackedVector2Array, spacing: float
) -> bool:
	if not map.bounds.grow(-EDGE_MARGIN).has_point(place) or map.is_land(place):
		return false
	for other: Vector2 in others:
		if other.distance_to(place) < spacing:
			return false
	var away: float = map.closest_coast_point(place).distance_to(place)
	return away >= balance.shoal_nearest and away <= balance.shoal_farthest


func to_dict() -> Dictionary:
	return {"id": id, "position": position, "is_under": is_under}


static func from_dict(data: Dictionary) -> FishShoal:
	var shoal := FishShoal.new()
	shoal.id = data["id"]
	shoal.position = data["position"]
	shoal.is_under = data["is_under"]
	return shoal
