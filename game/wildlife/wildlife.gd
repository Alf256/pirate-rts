class_name Wildlife
extends Node3D
## Peuple la carte : troupeaux des gisements de gibier, mouettes et poissons des
## côtes, baleines et dauphins au large. De la partie, il ne lit que le gibier restant.

const COASTS_PER_ISLAND: int = 2
const WHALES: int = 6
const DOLPHIN_PODS: int = 8
const SHOALS: int = 18
## Le grand large commence à cette distance des côtes.
const OPEN_SEA: float = 70.0
const POD_SPACING: float = 160.0
## Les poissons restent en vue des plages, sans les toucher.
const SHOAL_NEAREST: float = 18.0
const SHOAL_FARTHEST: float = 48.0
const SHOAL_SPACING: float = 100.0
const EDGE_MARGIN: float = 45.0
const ATTEMPTS: int = 600

## Troupeaux, par rang de leur gisement sur la carte.
var _herds: Dictionary[int, Herd] = {}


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
			_herds[index] = herd
	for island: PackedVector2Array in map.islands:
		for _coast: int in COASTS_PER_ISLAND:
			var point: Vector2 = island[random.randi() % island.size()]
			if map.bounds.has_point(point):
				var flock := Flock.new()
				_place(flock, point)
				flock.scale = Vector3.ONE * ModelScale.GULL
				flock.take_off()
	var pods: Array[Vector2] = _sea_places(
		map, random, WHALES + DOLPHIN_PODS, OPEN_SEA, INF, POD_SPACING
	)
	for index: int in pods.size():
		if index < WHALES:
			var whale := Whale.new()
			_place(whale, pods[index])
			whale.scale = Vector3.ONE * ModelScale.WHALE
			whale.dive()
		else:
			var pod := Pod.new()
			_place(pod, pods[index])
			pod.scale = Vector3.ONE * ModelScale.DOLPHIN
			pod.dive()
	for place: Vector2 in _sea_places(
		map, random, SHOALS, SHOAL_NEAREST, SHOAL_FARTHEST, SHOAL_SPACING
	):
		var shoal := Shoal.new()
		_place(shoal, place)
		shoal.scale = Vector3.ONE * ModelScale.FISH
		shoal.swim(random.randf() * 60.0)


## Un gisement hors de vue garde le nombre d'animaux que le joueur y a vu.
func show_view(view: PlayerView) -> void:
	for deposit: int in view.game_left:
		_herds[deposit].show_left(view.game_left[deposit])


func _place(group: AnimalGroup, point: Vector2, height: float = 0.0) -> void:
	group.position = MapSpace.to_scene(point) + Vector3.UP * height
	add_child(group)


## `count` lieux au plus, entre ces deux distances de la côte.
func _sea_places(
	map: SeaMap, random: RandomNumberGenerator, count: int,
	nearest: float, farthest: float, spacing: float
) -> Array[Vector2]:
	var places: Array[Vector2] = []
	if map.islands.is_empty():
		return places
	var area: Rect2 = map.bounds.grow(-EDGE_MARGIN)
	for _attempt: int in ATTEMPTS:
		if places.size() == count:
			break
		var point: Vector2 = area.position + Vector2(random.randf(), random.randf()) * area.size
		var is_free: bool = places.all(
			func(other: Vector2) -> bool: return other.distance_to(point) > spacing
		)
		if not is_free or map.is_land(point):
			continue
		var away: float = map.closest_coast_point(point).distance_to(point)
		if away > nearest and away < farthest:
			places.append(point)
	return places
