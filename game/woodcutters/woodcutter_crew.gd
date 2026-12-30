class_name WoodcutterCrew
extends Node3D
## Les quatre bûcherons d'une scierie. Chacun prend un arbre de la cargaison en cours, y marche,
## le frappe jusqu'à ce qu'il tombe, l'ébranche (`Limbing`) et rapporte une bille. La nuit, tous
## rentrent.

## Du tronc au ouistiti qui l'abat, en unités de carte. Un bûcheron se place d'après sa hache.
const REACH: float = 0.75
## Hauteur du sol que l'eau ne couvre jamais.
const DRY: float = 0.25
## Allure en unités par seconde. Un arbre lointain les presse : ils y sont en `HURRY` secondes.
const PACE: float = 1.6
const HURRY: float = 6.0
## Avec une bille sur l'épaule, il ne court pas.
const LOADED_PACE: float = 1.15
const LOADED_HURRY: float = 14.0
## Il se met de préférence derrière l'arbre couché, face à qui regarde la carte de face.
const FRONT := Vector2(1, 1)
## Écart entre deux points du chemin, pour suivre le relief.
const STEP: float = 1.0
## Le chemin du scieur, de la halle à sa porte, dans `WaysHome`.
const SAWYER: String = "/stand_sawyer_2"
## Pas, en radians, du détour autour du domaine.
const DETOUR: float = PI / 8.0


class Woodcutter:
	extends RefCounted
	var figure: MeshInstance3D
	var stroller: Stroller
	var tree: int = Forest.NO_TREE
	## De l'arbre à la porte.
	var trip: HomeTrip
	var pace: float = PACE
	## Direction de l'arbre.
	var aim: Vector2
	## Où il regarde en le frappant.
	var facing: Vector2
	## Ses gestes, ou null pour un ouistiti, qui n'a que celui de son métier.
	var pose: WorkPose
	var strokes: AxeStrokes
	var chopping: float = 0.0
	## Ce qu'il fait de l'arbre tombé, ou null.
	var limbing: Limbing
	var billet: Billet
	var billet_from: Transform3D


var _map: SeaMap
var _ground: Callable
var _sight: Callable
## Donne l'arbre qui tombe, ou null.
var _falling: Callable
var _place: Vector2
var _gate: Doorway
## De la halle à la porte du scieur, dans la scène.
var _indoors: Array[Vector3] = []
var _crew: Array[Woodcutter] = []
var _trees: PackedInt32Array = []
var _is_rest: bool = false
var _time: float = 0.0


func setup(
	map: SeaMap, ground: Callable, sight: Callable, falling: Callable = Callable()
) -> void:
	_map = map
	_ground = ground
	_sight = sight
	_falling = falling


## `gate` : la façade de la scierie, au milieu de `place`.
func live_in(faction: int, gate: Doorway, place: Vector2) -> void:
	_gate = gate
	_place = place
	_find_indoors(FactionModels.sawmill_at(faction, place))
	var model: Node3D = FactionModels.create(FactionModels.LABOURERS[faction])
	add_child(model)
	model.scale = Vector3.ONE * ModelScale.TOWNSFOLK
	for figure: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		var cutter := Woodcutter.new()
		cutter.figure = figure
		cutter.stroller = Stroller.new(figure)
		figure.visible = false
		figure.set_instance_shader_parameter(&"task", LabourersNode.Task.AXE)
		var paint: ShaderMaterial = figure.material_override
		if paint != null and paint.shader == FactionModels.PEOPLE["people"]:
			cutter.pose = WorkPose.new(figure)
			cutter.strokes = AxeStrokes.new(cutter.pose, self)
		_crew.append(cutter)


## Le joueur découvre cette scierie : ils sont déjà à l'ouvrage.
func start(trees: PackedInt32Array, is_rest: bool) -> void:
	show_trees(trees, is_rest)
	if not is_rest:
		for cutter: Woodcutter in _busy():
			cutter.trip.advance(INF, false)


## `trees` : ceux de la cargaison en cours encore debout, que le joueur voit.
func show_trees(trees: PackedInt32Array, is_rest: bool) -> void:
	_trees = trees
	_is_rest = is_rest
	if is_rest:
		return
	var taken: Array = _crew.map(func(cutter: Woodcutter) -> int: return cutter.tree)
	for tree: int in trees:
		if tree in taken:
			continue
		for index: int in _crew.size():
			if _crew[index].tree == Forest.NO_TREE:
				_send(_crew[index], tree)
				break


## Arbre de chacun, ou `Forest.NO_TREE`.
func trees() -> Array[int]:
	var found: Array[int] = []
	for cutter: Woodcutter in _crew:
		found.append(cutter.tree)
	return found


## Ceux qui frappent un arbre en ce moment.
func felling() -> Array[int]:
	var found: Array[int] = []
	for cutter: Woodcutter in _busy():
		if _is_felling(cutter):
			found.append(cutter.tree)
	return found


func figures() -> Array[MeshInstance3D]:
	var found: Array[MeshInstance3D] = []
	for cutter: Woodcutter in _crew:
		found.append(cutter.figure)
	return found


func _busy() -> Array[Woodcutter]:
	return _crew.filter(func(cutter: Woodcutter) -> bool: return cutter.tree != Forest.NO_TREE)


func _is_felling(cutter: Woodcutter) -> bool:
	return (
		not _is_rest and cutter.tree in _trees and cutter.limbing == null and not cutter.trip.is_away()
	)


func _send(cutter: Woodcutter, tree: int) -> void:
	var trunk: Transform3D = _map.forest().place_of(tree)
	var spot: Vector2 = MapSpace.to_map(trunk.origin)
	cutter.aim = _side_of(spot, MapSpace.to_map(FallingTree.heading(trunk.origin)))
	cutter.tree = tree
	var reach := Vector2(REACH, 0.0)
	if cutter.pose != null:
		reach = AxeStrokes.reach_standing(_radius_of(tree))
	cutter.facing = cutter.aim.rotated(-reach.angle())
	cutter.chopping = 0.0
	cutter.trip = HomeTrip.along(_way_from(spot - cutter.aim * reach.length()))
	cutter.pace = maxf(PACE, cutter.trip.length / HURRY)
	cutter.trip.finish()


func _radius_of(tree: int) -> float:
	var model: Mesh = Vegetation.model_of(_map.forest().species_of(tree))
	if model == null:
		return AxeStrokes.BITE
	return TreeParts.of(model).radius * _map.forest().place_of(tree).basis.get_scale().y


## D'où frapper : à l'opposé de la chute, ou du côté le plus haut s'il y a de l'eau.
func _side_of(trunk: Vector2, fall: Vector2) -> Vector2:
	var best: Vector2 = fall
	var highest: float = -INF
	for turn: float in [0.0, PI / 2.0, -PI / 2.0, PI]:
		var side: Vector2 = fall.rotated(turn)
		var height: float = _ground.call(trunk - side * REACH)
		if height > DRY:
			return side
		if height > highest:
			highest = height
			best = side
	return best


func _process(delta: float) -> void:
	_time += delta
	for index: int in _crew.size():
		var cutter: Woodcutter = _crew[index]
		if cutter.tree != Forest.NO_TREE:
			_move(cutter, delta, index)


func _move(cutter: Woodcutter, delta: float, index: int) -> void:
	if cutter.limbing != null:
		_limb(cutter, delta)
		return
	var is_homeward: bool = _is_rest or cutter.tree not in _trees
	if is_homeward and not _is_rest and not cutter.trip.is_away() and _starts_limbing(cutter):
		return
	cutter.trip.advance(cutter.pace * delta, is_homeward)
	if cutter.stroller.is_home(cutter.trip):
		cutter.stroller.forget()
		cutter.figure.visible = false
		if cutter.billet != null:
			cutter.billet.queue_free()
			cutter.billet = null
		if is_homeward and cutter.tree not in _trees:
			cutter.tree = Forest.NO_TREE
		return
	var place: Vector3 = cutter.trip.place()
	cutter.figure.visible = _is_seen(MapSpace.to_map(place))
	var is_felling: bool = _is_felling(cutter)
	var heading: Vector3 = cutter.trip.heading(is_homeward)
	if is_felling:
		heading = MapSpace.to_scene(cutter.facing)
	cutter.stroller.go(place, atan2(-heading.z, heading.x), delta, true)
	if cutter.pose == null:
		cutter.stroller.act(float(is_felling), 0.0, delta)
		cutter.figure.set_instance_shader_parameter(&"phase", LabourersNode.beat(_time, index))
	elif is_felling:
		cutter.chopping += delta
		var trunk: Vector3 = _on_ground(_map.forest().position_of(cutter.tree))
		cutter.strokes.strike(
			cutter.chopping + index * AxeStrokes.BEAT * 0.37, false,
			trunk + Vector3.UP * Limbing.WOOD_HEIGHT, delta
		)
	elif cutter.billet != null:
		Limbing.hold_loaded(cutter.pose, delta)
		_show_billet(cutter)
	else:
		cutter.pose.rest(delta)


## Son arbre vient de tomber sous ses yeux. Faux s'il n'y a rien à ébrancher : il rentre.
func _starts_limbing(cutter: Woodcutter) -> bool:
	if cutter.pose == null or cutter.billet != null or ArtStyle.is_cartoon or not _falling.is_valid():
		return false
	var root: Vector2 = _map.forest().position_of(cutter.tree)
	if _falling.call(cutter.tree) == null or not _is_seen(root):
		return false
	var trunk: Transform3D = _map.forest().place_of(cutter.tree)
	var side: Vector2 = MapSpace.to_map(FallingTree.heading(trunk.origin)).orthogonal()
	if side.dot(FRONT) < 0.0:
		side = -side
	# Il reste au sec.
	if _ground.call(root - side) < DRY and _ground.call(root + side) > DRY:
		side = -side
	cutter.pose.put(&"act_axe", 0.0)
	cutter.limbing = Limbing.new(
		cutter.pose, cutter.strokes, MapSpace.to_map(cutter.trip.place()),
		MapSpace.to_yaw(cutter.facing.angle()), root, side
	)
	return true


func _limb(cutter: Woodcutter, delta: float) -> void:
	var limbing: Limbing = cutter.limbing
	var is_seen: bool = _is_seen(limbing.place)
	if limbing.wants_tree():
		var fallen: FallingTree = _falling.call(cutter.tree)
		if fallen != null:
			limbing.tree = LimbedTree.take(fallen, limbing.facing(), _on_ground)
		if limbing.tree != null:
			add_child(limbing.tree)
			fallen.queue_free()
	if limbing.wants_tree() or not is_seen or (_is_rest and limbing.billet == null):
		_stop_limbing(cutter)
		return
	limbing.advance(delta)
	cutter.figure.visible = true
	cutter.stroller.go(_on_ground(limbing.place), limbing.yaw, delta, true)
	if limbing.billet != null:
		if cutter.billet == null:
			cutter.billet = limbing.billet
			cutter.billet_from = cutter.billet.transform
			add_child(cutter.billet)
		_show_billet(cutter, limbing.lifted())
	if limbing.is_done():
		_stop_limbing(cutter)


## Il rentre, avec sa bille s'il en a une. Ce qui reste de l'arbre disparaît.
func _stop_limbing(cutter: Woodcutter) -> void:
	var limbing: Limbing = cutter.limbing
	cutter.limbing = null
	cutter.pose.put(&"act_axe", 0.0)
	if limbing.tree != null:
		limbing.tree.leave()
	cutter.trip = HomeTrip.along(_way_from(limbing.place))
	cutter.pace = maxf(PACE, cutter.trip.length / HURRY)
	if cutter.billet != null:
		cutter.pace = maxf(LOADED_PACE, cutter.trip.length / LOADED_HURRY)
	else:
		cutter.pose.put(&"held", LabourersNode.Task.AXE)


## `share` : de l'herbe, 0, à son épaule, 1.
func _show_billet(cutter: Woodcutter, share: float = 1.0) -> void:
	var held: Transform3D = Limbing.on_shoulder(cutter.figure, cutter.stroller.gait.stride)
	if share < 1.0:
		held = cutter.billet_from.interpolate_with(held, share)
		held.origin += Vector3.UP * sin(share * PI) * 0.15
	cutter.billet.global_transform = held
	cutter.billet.visible = cutter.figure.visible


func _is_seen(place: Vector2) -> bool:
	return not _sight.is_valid() or _sight.call(place)


## De cette place à la porte, en contournant le domaine par sa clôture.
func _way_from(spot: Vector2) -> Array[Vector3]:
	var radius: float = SawmillYard.RADIUS
	var entrance: Vector2 = _place + _gate.outward * radius
	var points: Array[Vector2] = [spot]
	var angle: float = (spot - _place).angle()
	var target: float = (_gate.place - _place).angle()
	while absf(angle_difference(angle, target)) > DETOUR:
		if _is_clear(points[-1], entrance, radius):
			break
		angle = rotate_toward(angle, target, DETOUR)
		points.append(_place + Vector2.from_angle(angle) * radius / cos(DETOUR / 2.0))
	points.append(entrance)
	points.append(_gate.place)
	var way: Array[Vector3] = [_on_ground(spot)]
	for index: int in points.size() - 1:
		var steps: int = maxi(ceili(points[index].distance_to(points[index + 1]) / STEP), 1)
		for step: int in steps:
			way.append(_on_ground(points[index].lerp(points[index + 1], (step + 1.0) / steps)))
	way.append_array(_indoors)
	return way


func _is_clear(from: Vector2, to: Vector2, radius: float) -> bool:
	return Geometry2D.get_closest_point_to_segment(_place, from, to).distance_to(_place) > radius * 0.95


func _find_indoors(scene: PackedScene) -> void:
	var stand := Transform3D(
		Basis(Vector3.UP, MapSpace.to_yaw((_gate.outward).angle())).scaled(
			Vector3.ONE * ModelScale.BUILDING
		), _on_ground(_place)
	)
	var ways: Dictionary = WaysHome.TOWN.get(scene.resource_path.get_file().get_basename(), {})
	if not ways.has(SAWYER):
		_indoors = [_on_ground(_place)]
		return
	for step: Array in ways[SAWYER][1]:
		_indoors.append(stand * (step[1] as Vector3))


func _on_ground(point: Vector2) -> Vector3:
	return MapSpace.to_scene(point) + Vector3.UP * maxf(_ground.call(point) as float, 0.0)
