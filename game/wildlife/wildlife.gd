class_name Wildlife
extends Node3D
## Peuple la carte : troupeaux des gisements de gibier, mouettes et poissons des côtes,
## aras des forêts, baleines et dauphins au large. De la partie, il ne lit que ce que le
## joueur voit : gibier restant, arbres abattus et soldats.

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
## Part des carrés de forêt où vit une volée d'aras. Chaque île et chaque port ont la leur.
const PARROT_SHARE: float = 0.4
const PARROTS_PER_ISLAND: int = 2
## Celle d'un port se pose à cette distance de lui.
const PORT_PARROTS: float = 24.0
## Une volée va et vient entre deux coins de son île, éloignés d'autant.
const NEAREST_HAUNT: float = 60.0
const FARTHEST_HAUNT: float = 200.0
## Des soldats plus proches que cela font s'envoler les aras.
const FRIGHT_REACH: float = 7.0

## Troupeaux, par rang de leur gisement sur la carte.
var _herds: Dictionary[int, Herd] = {}
var _parrots: Array[Parrots] = []


## `ground` donne la hauteur du sol en un point de la carte. `felled` est la liste vivante des
## arbres abattus, celle de `MapDisplay`.
func show_wildlife(map: SeaMap, ground: Callable, felled: Dictionary[int, bool]) -> void:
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
	_settle_parrots(map, ground, felled)


## Un gisement hors de vue garde le nombre d'animaux que le joueur y a vu.
func show_view(view: PlayerView) -> void:
	for deposit: int in view.game_left:
		_herds[deposit].show_left(view.game_left[deposit])
	for unit: Soldiers in view.soldiers.values():
		if unit.ship_id == 0:
			for flock: Parrots in _parrots:
				flock.scare(unit.position, FRIGHT_REACH, Parrots.now())


## À appeler après `MapDisplay.show_event`, qui tient la liste des arbres abattus.
func show_event(event: MatchEvent) -> void:
	if event.type == WoodcuttingSystem.FELLED:
		for flock: Parrots in _parrots:
			flock.lose_trees(event.data[WoodcuttingSystem.TREES], Parrots.now())


func _settle_parrots(map: SeaMap, ground: Callable, felled: Dictionary[int, bool]) -> void:
	var random := RandomNumberGenerator.new()
	random.seed = 11
	var groves: Dictionary[Relief, Array] = {}
	for grove: Forest.Grove in map.forest().groves:
		if Parrots.can_live_in(grove):
			groves.get_or_add(grove.relief, []).append(grove)
	for relief: Relief in groves:
		var homes: Dictionary[Forest.Grove, Vector2] = {}
		for port: Vector2 in map.all_ports():
			var home: Vector2 = port - map.seaward(port).normalized() * PORT_PARROTS
			var closest: Forest.Grove = null
			var distance: float = PORT_PARROTS * 2.0
			for grove: Forest.Grove in groves[relief]:
				var tree: Vector2 = Parrots.closest_tree(
					map.forest(), grove, ground, home, distance
				)
				if tree.distance_to(home) < distance:
					distance = tree.distance_to(home)
					closest = grove
			if closest != null:
				homes[closest] = home
		var settled: int = homes.size()
		for grove: Forest.Grove in groves[relief]:
			if not homes.has(grove) and (
				settled < PARROTS_PER_ISLAND or random.randf() < PARROT_SHARE
			):
				homes[grove] = grove.area.get_center()
				settled += 1
		for grove: Forest.Grove in homes:
			var haunts: Array[Forest.Grove] = [grove]
			var others: Array = groves[relief].filter(func(other: Forest.Grove) -> bool:
				var away: float = other.area.get_center().distance_to(grove.area.get_center())
				return away > NEAREST_HAUNT and away < FARTHEST_HAUNT
			)
			if not others.is_empty():
				haunts.append(others[random.randi() % others.size()])
			var flock := Parrots.new()
			flock.settle(map.forest(), haunts, homes[grove], ground, felled, _parrots.size())
			_parrots.append(flock)
			add_child(flock)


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
