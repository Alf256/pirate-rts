extends SceneTree
## Fabrique `game/ports/ways_home.gd` : le chemin de chaque habitant et ouvrier d'un bâtiment
## jusqu'à une porte, et le plan au sol des exploitations. À relancer quand un modèle change :
## `scripts/godot.sh --headless -s tools/ways_home.gd`

const TARGET: String = "res://game/ports/ways_home.gd"
## Encombrement d'un passant, comme dans `building_life_test.gd`, avec un peu de marge.
const HEIGHT: float = 2.9
const GIRTHS: Array[float] = [0.145, 0.13, 0.121]
const ANKLE: float = 0.28
const BROW: float = 0.9
## Pas de la recherche, en unités du modèle, et plus haute marche.
const CELL: float = 0.18
const STEPS_UP: Array[float] = [0.32, 0.62, 0.62]
const FARTHEST: float = 18.0
## Le pas de la porte : où l'on s'arrête devant elle.
const DOORSTEP: float = 0.95
## Un hangar ouvert n'a pas de porte : on y entre jusqu'à ne plus se voir, sous le toit. De
## combien de côtés sur huit il doit cacher quelqu'un, de la hauteur de la caméra.
const SHELTERS: Array[int] = [8, 7, 6]
const VIEW_SLOPE: float = 0.9
## Les portes de l'atlas (`tools/models/pictures.js`).
const DOOR: Rect2 = Rect2(208.0 / 512.0, 0.0, 200.0 / 512.0, 380.0 / 512.0)
const COLUMNS: int = 4
const ROWS: int = 5
const NEIGHBOURS: Array[Vector2i] = [
	Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1),
	Vector2i(1, 1), Vector2i(1, -1), Vector2i(-1, 1), Vector2i(-1, -1),
]
## Ceux qui restent dehors la nuit.
const OUTDOORS: Array[String] = ["guard", "hen", "musketeer", "pikeman"]


class Door:
	var center: Vector3
	var outward: Vector3


## Un modèle posé, avec tout ce que ses niveaux lui ajoutent.
class Place:
	var title: String
	var model: Node3D
	var solid := TriangleMesh.new()
	var doors: Array[Door] = []
	var scale: float
	## Le tronçon d'une aile et ses abords, vus de dessus ; vide ailleurs.
	var limits := Rect2()
	## Les gens que les niveaux ajoutent : repère et place.
	var newcomers: Array[Array] = []


var _ways: Dictionary[String, Dictionary] = {}
var _plans: Dictionary[String, Array] = {}
var _missing: PackedStringArray = []
var _sheltered: PackedStringArray = []
## Réglages de la recherche en cours.
var _girth: float = GIRTHS[0]
var _step_up: float = STEPS_UP[0]
## 0 : on cherche une porte.
var _shelter: int = 0


func _init() -> void:
	run.call_deferred()


func run() -> void:
	for faction: int in FactionModels.PORTS:
		_add_ways([FactionModels.PORTS[faction]] + _upgrades_of(Building.NONE, faction), ModelScale.PORT)
	for building: int in Building.NAMES:
		if building in [Building.HOUSE, Building.TAVERN]:
			continue
		for faction: int in FactionModels.PORTS:
			if Building.UNIQUE.get(building, faction) != faction or faction == Faction.ENGLISH:
				continue
			var scenes: Array = [FactionModels.building_scene(building, faction)]
			scenes.append_array(_upgrades_of(building, faction))
			if Building.is_exploitation(building):
				scenes.append(ReserveModels.scene(faction, Building.HARVESTS[building], building))
			if building == Building.SAWMILL:
				scenes.append(FarmhouseModels.sawyer_scene(faction, Balance.MAX_LEVEL))
			if PortWing.PIECES.has(building):
				for face: int in PortWing.FACES:
					var wing: PortWing = _wing_of(building, face)
					for piece: StringName in wing.quay + wing.yard:
						_add_ways(scenes, ModelScale.BUILDING, wing, piece, faction)
			else:
				_add_ways(scenes, ModelScale.BUILDING)
			if building == Building.SAWMILL:
				scenes[0] = FactionModels.PIT_SAWMILLS[faction]
				_add_ways(scenes, ModelScale.BUILDING)
	for faction: int in FarmhouseModels.HOUSES:
		for level: int in range(1, Balance.MAX_LEVEL + 1):
			if FarmhouseModels.house_scene(faction, level, Goods.FOOD) in FarmhouseModels.FRENCH_FARMS:
				var farm: PackedScene = FarmhouseModels.FRENCH_FARMS[level - 1]
				_add_ways([
					farm, FarmhouseModels.trade_scene(Goods.FOOD, level),
					ReserveModels.scene(faction, Goods.FOOD),
				], ModelScale.BUILDING)
				_add_plan(farm, ModelScale.BUILDING)
			var scenes: Array = [FarmhouseModels.house_scene(faction, level, Goods.STONE)]
			for goods: int in [Goods.FOOD, Goods.STONE, Goods.FURS]:
				scenes.append(FarmhouseModels.trade_scene(goods, level))
				scenes.append(ReserveModels.scene(faction, goods))
			_add_ways(scenes, ModelScale.BUILDING)
			_add_plan(scenes[0], ModelScale.BUILDING)
	for sizes: Array in [FarmhouseModels.CROPS, FarmhouseModels.FORGE, FarmhouseModels.FURS]:
		for scene: PackedScene in sizes:
			_add_plan(scene, ModelScale.BUILDING)
	for stores: Dictionary in ReserveModels.STORES.values():
		for goods: int in stores:
			if goods != Goods.WOOD:
				_add_plan(stores[goods], ModelScale.BUILDING)
	for goods: int in DepositLayouts.MODELS:
		var is_rooted: bool = goods in Forest.FIELDS
		for scene: PackedScene in DepositLayouts.MODELS[goods]:
			_add_plan(scene, ModelScale.DEPOSIT, 0.0 if is_rooted else DepositNode.SINK)
	for scene: PackedScene in DepositNode.FENCES.values():
		_add_plan(scene, ModelScale.DEPOSIT)
	_add_plan(WheatFieldNode.MODEL, ModelScale.DEPOSIT)
	for scene: PackedScene in FarmhouseModels.BAKERIES:
		_add_plan(scene, ModelScale.BUILDING)
	for scene: PackedScene in DepositNode.YARDS.values():
		_add_plan(scene, ModelScale.DEPOSIT)
	_add_plan(DepositNode.ROCK_FENCE, 1.0)
	_write()
	print("SANS PORTE ", _missing.size(), "\n", "\n".join(_missing))
	print("SOUS UN TOIT ", _sheltered.size(), "\n", "\n".join(_sheltered))
	quit()


func _upgrades_of(building: int, faction: int) -> Array:
	if not FactionModels.UPGRADES.has(building):
		return []
	return range(2, Balance.MAX_LEVEL + 1).map(func(level: int) -> PackedScene:
		return FactionModels.upgrade_scene(building, level, faction))


func _wing_of(building: int, face: int) -> PortWing:
	var wing: PortWing = PortWing.create(
		Waterfront.create(SeaMap.open_sea(), Vector2.ZERO), building, 1,
		PortWing.ORDERS[building][face] as Array, 1.0
	)
	wing.face = face
	return wing


func _name_of(scene: PackedScene) -> String:
	return scene.resource_path.get_file().get_basename()


## `piece` : ne garde que ce tronçon d'une aile, dont les voisins changent d'un port à l'autre.
func _place(
	scenes: Array, scale: float, wing: PortWing = null, piece: StringName = &"", faction: int = 0
) -> Place:
	var place := Place.new()
	place.title = _name_of(scenes[0])
	place.scale = scale
	var faces := PackedVector3Array()
	for scene: PackedScene in scenes:
		var model: Node3D = FactionModels.create(scene)
		root.add_child(model)
		if wing != null:
			model.scale = Vector3.ONE * ModelScale.BUILDING
			WingModel.follow(model, model.global_transform, wing)
			WingFloor.lay(model, wing, faction)
			for part: Node in WingModel._parts_of(model, WingModel.WALLS + WingModel.DECKS):
				if part.name.split("_")[1] != piece:
					part.free()
		var into: Transform3D = model.global_transform.affine_inverse()
		for part: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
			var here: Transform3D = into * part.global_transform
			for surface: int in part.mesh.get_surface_count():
				# Les plants laissent passer.
				var material: Material = part.mesh.surface_get_material(surface)
				if material != null and material.resource_name == DepositNode.CROPS:
					continue
				faces.append_array(here * _faces_of(part.mesh, surface, place, here))
		if place.model == null:
			place.model = model
		else:
			for mark: Node in model.find_children("*_*", "Node3D", true, false):
				place.newcomers.append([String(mark.name), TownLife.within(model, mark as Node3D).origin])
			model.free()
	if scenes[0] in FactionModels.PORTS.values():
		faces.append_array(_stock())
	place.solid.create_from_faces(faces)
	if wing != null:
		var body: Node3D = place.model.find_children("body_%s*" % piece, "Node3D", true, false)[0]
		var metre: float = PortWing.METRE / ModelScale.BUILDING
		var back: float = (
			PortWing.QUAY_BACK if piece in wing.quay else (PortWing.PIECES[wing.building][piece] as Vector2).y
		) * metre
		var half: float = wing.length_of(piece) / ModelScale.BUILDING / 2.0
		place.limits = Rect2(
			body.position.x + back, body.position.z - half, PortWing.FRONT * metre - back, half * 2.0
		)
	return place


## Les piles de caisses du stock, que `PortNode` montre ou non.
func _stock() -> PackedVector3Array:
	var faces := PackedVector3Array()
	var port: Node = (load("res://game/ports/port_node.tscn") as PackedScene).instantiate()
	for pile: Node3D in port.get_node("Body/Crates").get_children():
		for part: MeshInstance3D in pile.find_children("*", "MeshInstance3D", true, false):
			faces.append_array(TownLife.within(port.get_node("Body"), part) * part.mesh.get_faces())
	port.free()
	return faces


## Les triangles de cette surface. Note les portes peintes au passage.
func _faces_of(mesh: Mesh, surface: int, place: Place, here: Transform3D) -> PackedVector3Array:
	var arrays: Array = mesh.surface_get_arrays(surface)
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var uvs: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV] if arrays[Mesh.ARRAY_TEX_UV] != null else PackedVector2Array()
	var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX] if arrays[Mesh.ARRAY_INDEX] != null else PackedInt32Array(range(points.size()))
	var is_atlas: bool = mesh.surface_get_material(surface) != null and mesh.surface_get_material(surface).resource_name == "atlas"
	var faces := PackedVector3Array()
	for corner: int in range(0, indices.size(), 3):
		var ends: Array[Vector3] = [points[indices[corner]], points[indices[corner + 1]], points[indices[corner + 2]]]
		faces.append_array(ends)
		if not is_atlas or uvs.is_empty() or not _is_door(uvs[indices[corner]], uvs[indices[corner + 1]], uvs[indices[corner + 2]]):
			continue
		# Le milieu du plus long côté est celui de la porte.
		var door := Door.new()
		var longest: float = 0.0
		for side: int in 3:
			var from: Vector3 = ends[side]
			var to: Vector3 = ends[(side + 1) % 3]
			if from.distance_to(to) > longest:
				longest = from.distance_to(to)
				door.center = here * ((from + to) / 2.0)
		door.center.y = minf((here * ends[0]).y, minf((here * ends[1]).y, (here * ends[2]).y))
		door.outward = (here.basis * (ends[2] - ends[0]).cross(ends[1] - ends[0])).normalized()
		if absf(door.outward.y) < 0.2 and not place.doors.any(func(other: Door) -> bool:
			return other.center.distance_to(door.center) < 0.1):
			place.doors.append(door)
	return faces


func _is_door(a: Vector2, b: Vector2, c: Vector2) -> bool:
	for uv: Vector2 in [a, b, c]:
		var spot := Vector2(uv.x * COLUMNS, uv.y * ROWS - (ROWS - 1))
		if spot.y < 0.0 or not DOOR.has_point(Vector2(fposmod(spot.x, 1.0), spot.y)):
			return false
	return true


static func _add_stop(stops: Dictionary[String, Array], mark: String, part: String, spot: Vector3) -> void:
	var words: PackedStringArray = mark.split("_")
	if words[0] not in ["stand", "walk", "round"] or words[1] in OUTDOORS:
		return
	var route: String = mark if words[0] == "stand" else "%s_%s_%s" % [words[0], words[1], words[2]]
	stops.get_or_add("%s/%s" % [part, route], []).append(spot)


func _add_ways(
	scenes: Array, scale: float, wing: PortWing = null, piece: StringName = &"", faction: int = 0
) -> void:
	var place: Place = _place(scenes, scale, wing, piece, faction)
	var ways: Dictionary = _ways.get_or_add(place.title, {})
	var stops: Dictionary[String, Array] = {}
	for mark: Node in place.model.find_children("*_*", "Node3D", true, false):
		_add_stop(stops, mark.name, _part_of(mark, place.model), TownLife.within(place.model, mark as Node3D).origin)
	# Seul un port anime les gens de ses niveaux.
	if scenes[0] in FactionModels.PORTS.values():
		for newcomer: Array in place.newcomers:
			_add_stop(stops, newcomer[0], "", newcomer[1])
	for key: String in stops:
		if ways.has(key):
			continue
		var title: String = "%s %s" % [place.title, key]
		var best: Array[Vector3] = []
		var is_from_end: bool = false
		for shelter: int in [0] + SHELTERS:
			_shelter = shelter
			for looseness: int in GIRTHS.size():
				_girth = GIRTHS[looseness]
				_step_up = STEPS_UP[looseness]
				for end: int in 1 if "round_" in key else mini(stops[key].size(), 2):
					var found: Array[Vector3] = _way_from(place, stops[key][-end])
					if not found.is_empty() and (best.is_empty() or _length(found) < _length(best)):
						best = found
						is_from_end = end == 1
				if not best.is_empty():
					break
			if not best.is_empty():
				if shelter > 0:
					_sheltered.append(title)
				break
		_girth = GIRTHS[0]
		_step_up = STEPS_UP[0]
		_shelter = 0
		if best.size() == 1 and title not in _sheltered:
			# Déjà devant sa porte : un pas suffit.
			best.append(best[0] + _toward_door(place, best[0]) * 0.06)
		# Déjà hors de vue : il n'a pas à marcher.
		if best.size() < 2:
			_missing.append("%s %s (%d portes)" % [place.title, key, place.doors.size()])
			continue
		ways[key] = [is_from_end, best.map(func(point: Vector3) -> Array: return _anchored(place, point))]
	place.model.free()


static func _part_of(mark: Node, model: Node3D) -> String:
	return "" if mark.get_parent() == model or model.is_ancestor_of(mark) and not String(mark.get_parent().name).contains("body_") else String(mark.get_parent().name)


## Un point de l'aile d'un port se retient par rapport au tronçon le plus proche, qui tourne
## avec le rivage.
func _anchored(place: Place, point: Vector3) -> Array:
	var nearest: Node3D = null
	for part: Node3D in place.model.find_children("body_*", "Node3D", true, false):
		if nearest == null or part.position.distance_to(point) < nearest.position.distance_to(point):
			nearest = part
	if nearest == null:
		return ["", point]
	return [String(nearest.name), nearest.transform.affine_inverse() * point]


static func _length(way: Array[Vector3]) -> float:
	var total: float = 0.0
	for index: int in way.size() - 1:
		total += way[index].distance_to(way[index + 1])
	return total


## Le plus court chemin de `from` au pas d'une porte, ou rien.
func _way_from(place: Place, from: Vector3) -> Array[Vector3]:
	var start := Vector2i.ZERO
	var heights: Dictionary[Vector2i, float] = {start: from.y}
	var costs: Dictionary[Vector2i, float] = {start: 0.0}
	var before: Dictionary[Vector2i, Vector2i] = {}
	var rows: Dictionary[int, Array] = {0: [start]}
	var ring: int = 0
	var last: int = 0
	while ring <= last:
		for cell: Vector2i in rows.get(ring, []):
			if int(costs[cell] / CELL) < ring:
				continue
			var here: Vector3 = _point(from, cell, heights[cell])
			if _is_doorstep(place, here):
				return _straightened(place, from, cell, before, heights)
			for step: Vector2i in NEIGHBOURS:
				var next: Vector2i = cell + step
				var cost: float = costs[cell] + step.length() * CELL
				if cost > FARTHEST or costs.get(next, INF) <= cost:
					continue
				var floor_height: float = _floor_at(place, _point(from, next, heights[cell]))
				if is_nan(floor_height) or not _is_free(place, _point(from, next, floor_height)):
					continue
				var there: Vector3 = _point(from, next, floor_height)
				if not range(1, 12).all(func(part: int) -> bool:
					return _is_free(place, here.lerp(there, part / 12.0))):
					continue
				costs[next] = cost
				heights[next] = floor_height
				before[next] = cell
				var rank: int = int(cost / CELL)
				rows.get_or_add(rank, []).append(next)
				last = maxi(last, rank)
		ring += 1
	return []


static func _point(from: Vector3, cell: Vector2i, height: float) -> Vector3:
	return Vector3(from.x + cell.x * CELL, height, from.z + cell.y * CELL)


func _is_doorstep(place: Place, spot: Vector3) -> bool:
	if _shelter > 0:
		return _hidden_sides(place, spot) >= _shelter
	return place.doors.any(func(door: Door) -> bool:
		var gap: Vector3 = spot - door.center
		return (
			absf(gap.y) < 0.4 and gap.dot(door.outward) > 0.0
			and gap.dot(door.outward) < DOORSTEP
			and absf(gap.cross(door.outward).y) < 0.3
		))


static func _toward_door(place: Place, spot: Vector3) -> Vector3:
	var nearest: Door = place.doors[0]
	for door: Door in place.doors:
		if door.center.distance_to(spot) < nearest.center.distance_to(spot):
			nearest = door
	var way: Vector3 = nearest.center - spot
	return Vector3(way.x, 0.0, way.z).normalized()


func _hidden_sides(place: Place, spot: Vector3) -> int:
	var middle: Vector3 = spot + Vector3.UP * HEIGHT * ModelScale.TOWNSFOLK / place.scale * 0.6
	if place.solid.intersect_ray(middle, Vector3.UP).is_empty():
		return 0
	var hidden: int = 0
	for side: int in 8:
		var toward: Vector3 = Vector3(1.0, VIEW_SLOPE, 0.0).normalized().rotated(Vector3.UP, side * PI / 4.0)
		hidden += int(not place.solid.intersect_ray(middle, toward).is_empty())
	return hidden


## Hauteur du sol sous ce point, à une marche près, ou NAN. L'île est à zéro.
func _floor_at(place: Place, spot: Vector3) -> float:
	if place.limits.has_area() and not place.limits.has_point(Vector2(spot.x, spot.z)):
		return NAN
	var hit: Dictionary = place.solid.intersect_ray(spot + Vector3.UP * _step_up, Vector3.DOWN)
	var height: float = -INF if hit.is_empty() else (hit["position"] as Vector3).y
	if spot.y < 0.1:
		height = maxf(height, 0.0)
	return height if absf(height - spot.y) <= _step_up else NAN


func _is_free(place: Place, spot: Vector3) -> bool:
	var size: float = HEIGHT * ModelScale.TOWNSFOLK / place.scale
	for side: int in 8:
		var foot: Vector3 = spot + Vector3.RIGHT.rotated(Vector3.UP, side * PI / 4.0) * _girth * size
		if not place.solid.intersect_segment(
			foot + Vector3.UP * ANKLE * size, foot + Vector3.UP * BROW * size
		).is_empty():
			return false
	return true


## Le chemin sans ses points inutiles.
func _straightened(
	place: Place, from: Vector3, goal: Vector2i, before: Dictionary[Vector2i, Vector2i],
	heights: Dictionary[Vector2i, float]
) -> Array[Vector3]:
	var points: Array[Vector3] = [_point(from, goal, heights[goal])]
	while before.has(goal):
		goal = before[goal]
		points.push_front(_point(from, goal, heights[goal]))
	var way: Array[Vector3] = [points[0]]
	var index: int = 0
	while index < points.size() - 1:
		var next: int = points.size() - 1
		while next > index + 1 and not _is_straight(place, points, index, next):
			next -= 1
		way.append(points[next])
		index = next
	return _until_blocked(place, way)


## S'arrête juste avant ce qu'une recherche case par case aurait manqué.
func _until_blocked(place: Place, way: Array[Vector3]) -> Array[Vector3]:
	var trip: HomeTrip = HomeTrip.along(way)
	var kept: Array[Vector3] = [way[0]]
	var reached: float = 0.0
	for index: int in range(1, way.size()):
		var span: float = way[index - 1].distance_to(way[index])
		for step: int in range(1, ceili(span / 0.005)):
			if reached + step * 0.005 > 0.1 and not _is_free(place, trip._at(reached + step * 0.005)):
				kept.append(trip._at(maxf(reached + step * 0.005 - 0.04, reached)))
				return kept
		reached += span
		kept.append(way[index])
	return kept


func _is_straight(place: Place, points: Array[Vector3], from: int, to: int) -> bool:
	var span: float = points[from].distance_to(points[to])
	for step: int in range(1, ceili(span / 0.03)):
		var spot: Vector3 = points[from].lerp(points[to], step * 0.03 / span)
		var ground: float = _floor_at(place, spot)
		if is_nan(ground) or absf(ground - spot.y) > 0.05 or not _is_free(place, spot):
			return false
	return true


## Plan au sol, en unités de carte : ce qu'un ouvrier contourne, et les portes. `ground` : le
## sol de l'île dans ce modèle, qui peut être enfoncé.
func _add_plan(scene: PackedScene, scale: float, ground: float = 0.0) -> void:
	if _plans.has(_name_of(scene)):
		return
	var place: Place = _place([scene], scale)
	var box := Rect2()
	for part: MeshInstance3D in place.model.find_children("*", "MeshInstance3D", true, false):
		var bounds: AABB = place.model.global_transform.affine_inverse() * part.global_transform * part.get_aabb()
		var flat := Rect2(bounds.position.x, bounds.position.z, bounds.size.x, bounds.size.z)
		box = flat if box.size == Vector2.ZERO else box.merge(flat)
	box = Rect2(box.position * scale, box.size * scale).grow(FarmPath.CELL)
	var first := Vector2i((box.position / FarmPath.CELL).floor())
	var last := Vector2i((box.end / FarmPath.CELL).ceil())
	_girth = GIRTHS[1]
	var rows: PackedStringArray = []
	for row: int in range(first.y, last.y + 1):
		var line: String = ""
		for column: int in range(first.x, last.x + 1):
			var spot := Vector3(column, 0.0, row) * FarmPath.CELL / scale
			spot.y = ground
			line += "." if _is_cell_free(place, spot) else "#"
		rows.append(line.rstrip("."))
	_girth = GIRTHS[0]
	var doors: Array = []
	for door: Door in place.doors:
		if door.center.y > 0.6:
			continue
		# Devant la porte, ou devant l'auvent si l'on ne passe pas entre ses poteaux.
		for reach: int in range(3, 25):
			var step: Vector3 = (door.center + door.outward * reach * 0.1) * scale
			if _is_outside(rows, Vector2i((Vector2(step.x, step.z) / FarmPath.CELL).round()) - first):
				doors.append(Vector2(step.x, step.z).snappedf(0.01))
				break
	_plans[_name_of(scene)] = [first, rows, doors]
	place.model.free()


## Toute la case, pour ne manquer ni un piquet ni un poteau.
func _is_cell_free(place: Place, spot: Vector3) -> bool:
	for index: int in 9:
		var shift := Vector3(index % 3 - 1, 0.0, index / 3 - 1) * FarmPath.CELL * 0.45 / place.scale
		if not _is_free(place, spot + shift):
			return false
	return true


## Vrai si l'on sort du plan depuis cette case.
static func _is_outside(rows: PackedStringArray, start: Vector2i) -> bool:
	var seen: Dictionary[Vector2i, bool] = {start: true}
	var waiting: Array[Vector2i] = [start]
	while not waiting.is_empty():
		var cell: Vector2i = waiting.pop_back()
		if cell.x < 0 or cell.y < 0 or cell.y >= rows.size():
			return true
		if cell.x >= rows[cell.y].length():
			if cell.x > 200:
				return true
		elif rows[cell.y][cell.x] == "#":
			continue
		for step: Vector2i in NEIGHBOURS.slice(0, 4):
			if not seen.has(cell + step):
				seen[cell + step] = true
				waiting.append(cell + step)
	return false


func _write() -> void:
	var text: String = """class_name WaysHome
extends RefCounted
## Fabriqué par `tools/ways_home.gd` : ne pas modifier à la main.

## Pour chaque modèle, le chemin de chaque habitant jusqu'à sa porte. Vrai s'il part du bout de
## son va-et-vient, puis les points : un tronçon d'aile de port ou rien, et la place.
const TOWN: Dictionary[String, Dictionary] = {
"""
	for title: String in _ways:
		if _ways[title].is_empty():
			continue
		text += "\t\"%s\": {\n" % title
		for key: String in _ways[title]:
			var points: PackedStringArray = []
			for point: Array in _ways[title][key][1]:
				var at: Vector3 = point[1]
				points.append("[\"%s\", Vector3(%.3f, %.3f, %.3f)]" % [point[0], at.x, at.y, at.z])
			text += "\t\t\"%s\": [%s, [%s]],\n" % [key, _ways[title][key][0], ", ".join(points)]
		text += "\t},\n"
	text += "}\n## Plan au sol des exploitations : première case, rangées (`#` : obstacle) et portes.\nconst PLANS: Dictionary[String, Array] = {\n"
	for title: String in _plans:
		text += "\t\"%s\": [Vector2i%s, [\n" % [title, _plans[title][0]]
		for row: String in _plans[title][1]:
			text += "\t\t\"%s\",\n" % row
		text += "\t], %s],\n" % var_to_str(_plans[title][2]).replace("\n", "")
	text += "}\n"
	var file: FileAccess = FileAccess.open(TARGET, FileAccess.WRITE)
	file.store_string(text)
	file.close()
