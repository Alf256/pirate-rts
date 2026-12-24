class_name Wildlife
extends Node3D
## Peuple la carte : troupeaux des gisements de gibier, mouettes des côtes,
## baleines et dauphins au large. Ne reçoit que la carte, jamais la partie.

const COASTS_PER_ISLAND: int = 2
const WHALES: int = 4
const DOLPHIN_PODS: int = 6
## Le grand large commence à cette distance des côtes.
const OPEN_SEA: float = 48.0
const POD_SPACING: float = 130.0
const EDGE_MARGIN: float = 45.0
const ATTEMPTS: int = 600


## `ground` donne la hauteur du sol en un point de la carte.
func show_wildlife(map: SeaMap, ground: Callable) -> void:
	var random := RandomNumberGenerator.new()
	random.seed = 5
	for index: int in map.deposits.size():
		var deposit: Deposit = map.deposits[index]
		if deposit.goods == Goods.FURS:
			var height: float = ground.call(deposit.position)
			var herd := Herd.new()
			_place(herd, deposit.position, height)
			herd.settle(deposit.position, ground, index)
	for island: PackedVector2Array in map.islands:
		for _coast: int in COASTS_PER_ISLAND:
			var point: Vector2 = island[random.randi() % island.size()]
			if map.bounds.has_point(point):
				var flock := Flock.new()
				_place(flock, point)
				flock.scale = Vector3.ONE * ModelScale.SHIP
				flock.take_off()
	var pods: Array[Vector2] = _open_sea_places(map, random)
	for index: int in pods.size():
		var pod := Pod.new()
		_place(pod, pods[index])
		pod.scale = Vector3.ONE * ModelScale.SHIP
		if index < WHALES:
			pod.dive_as_whale()
		else:
			pod.dive_as_dolphins()


func _place(group: AnimalGroup, point: Vector2, height: float = 0.0) -> void:
	group.position = MapSpace.to_scene(point) + Vector3.UP * height
	add_child(group)


func _open_sea_places(map: SeaMap, random: RandomNumberGenerator) -> Array[Vector2]:
	var places: Array[Vector2] = []
	if map.islands.is_empty():
		return places
	var area: Rect2 = map.bounds.grow(-EDGE_MARGIN)
	for _attempt: int in ATTEMPTS:
		if places.size() == WHALES + DOLPHIN_PODS:
			break
		var point: Vector2 = area.position + Vector2(random.randf(), random.randf()) * area.size
		var is_free: bool = places.all(
			func(other: Vector2) -> bool: return other.distance_to(point) > POD_SPACING
		)
		if is_free and not map.is_land(point) and (
			map.closest_coast_point(point).distance_to(point) > OPEN_SEA
		):
			places.append(point)
	return places
