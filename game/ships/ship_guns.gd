class_name ShipGuns
extends Node3D
## Canons équipés d'un navire, posés sur les repères de son modèle : ceux des sabords, puis
## ceux du pont, du milieu vers les bouts. Chaque flanc montre les canons qu'il tire. Se pose
## sur le modèle et se balance avec lui.

const DECK_SCENE: PackedScene = preload("res://assets/models/ship_cannon.glb")
const PORT_SCENE: PackedScene = preload("res://assets/models/ship_barrel.glb")
const LID_SCENE: PackedScene = preload("res://assets/models/ship_lid.glb")
const WISP: PackedScene = preload("res://game/combat/gun_wisp.tscn")
## Un canon à longue portée a un tube plus long.
const LONG_STRETCH: float = 1.35
## Recul, dans les unités du canon, et durées pour reculer puis revenir.
const RECOIL: float = 0.35
const KICK: float = 0.08
const RETURN: float = 1.6
## Bouffées de fumée par canon.
const WISP_PUFFS: int = 6


class Mount:
	extends RefCounted
	var place: Transform3D
	var is_deck: bool
	## Rang parmi les canons du même dessin.
	var index: int
	var is_long: bool
	## Secondes depuis son dernier tir.
	var elapsed: float = INF

	func pose() -> Transform3D:
		var back: float = RECOIL * smoothstep(0.0, KICK, elapsed) * (
			1.0 - smoothstep(KICK, RETURN, elapsed)
		)
		var stretch := Vector3(LONG_STRETCH if is_long else 1.0, 1.0, 1.0)
		return place * Transform3D(Basis.from_scale(stretch), Vector3.LEFT * back)


## Repères de chaque flanc, dans l'ordre où ils s'arment.
var _larboard: Array[Mount] = []
var _starboard: Array[Mount] = []
var _broadside: Dictionary[int, int] = {}
var _deck: MultiMesh
var _ports: MultiMesh
## Le mantelet de chaque sabord armé, ouvert.
var _lids: MultiMesh
var _deck_muzzle: Vector3
var _port_muzzle: Vector3


## `model` : navire tout juste créé.
static func create(model: Node3D) -> ShipGuns:
	var guns := ShipGuns.new()
	guns.name = "Guns"
	for kind: String in ["deckgun", "gunport"]:
		for mark: Node3D in model.find_children(kind + "_*", "Node3D", true, false):
			var mount := Mount.new()
			mount.place = mark.transform
			mount.is_deck = kind == "deckgun"
			(guns._larboard if mark.position.z < 0.0 else guns._starboard).append(mount)
	for side: Array[Mount] in [guns._larboard, guns._starboard]:
		side.sort_custom(func(one: Mount, other: Mount) -> bool:
			if one.is_deck != other.is_deck:
				return other.is_deck
			return absf(one.place.origin.x) < absf(other.place.origin.x)
		)
	guns._deck = guns._add_drawing(DECK_SCENE)
	guns._ports = guns._add_drawing(PORT_SCENE)
	guns._lids = guns._add_drawing(LID_SCENE)
	guns._deck_muzzle = _muzzle_of(DECK_SCENE)
	guns._port_muzzle = _muzzle_of(PORT_SCENE)
	guns.set_process(false)
	return guns


## `broadside` : canons de chaque flanc, par sorte.
func show_guns(broadside: Dictionary[int, int]) -> void:
	if broadside == _broadside:
		return
	_broadside = broadside.duplicate()
	var count: int = 0
	var long_count: int = 0
	for gun: int in broadside:
		count += broadside[gun]
		if GunType.range_of(gun) == GunType.LONG:
			long_count += broadside[gun]
	var ranks: Array[int] = [0, 0]
	for side: Array[Mount] in [_larboard, _starboard]:
		for rank: int in mini(count, side.size()):
			var mount: Mount = side[rank]
			mount.is_long = rank < long_count
			mount.index = ranks[int(mount.is_deck)]
			ranks[int(mount.is_deck)] += 1
	_ports.instance_count = ranks[0]
	_lids.instance_count = ranks[0]
	_deck.instance_count = ranks[1]
	for mount: Mount in _shown(true) + _shown(false):
		_draw(mount)
		if not mount.is_deck:
			_lids.set_instance_transform(mount.index, mount.place)


## Bouches, dans la scène, des canons de ce flanc qui tirent. Les plus longs portent le plus
## loin : ils passent d'abord.
func muzzles(to_larboard: bool, count: int) -> PackedVector3Array:
	var places: PackedVector3Array = []
	for mount: Mount in _shown(to_larboard).slice(0, count):
		places.append(global_transform * _muzzle(mount))
	return places


## Ces canons reculent, puis fument quelques secondes.
func fire(to_larboard: bool, count: int) -> void:
	var firing: Array[Mount] = _shown(to_larboard).slice(0, count)
	if firing.is_empty():
		return
	var mouths: PackedVector3Array = []
	for index: int in firing.size():
		firing[index].elapsed = -BroadsideEffect.shot_delay(index)
		mouths.append(_muzzle(firing[index]))
	set_process(true)
	var wisp: CPUParticles3D = WISP.instantiate()
	wisp.emission_shape = CPUParticles3D.EMISSION_SHAPE_POINTS
	wisp.emission_points = mouths
	wisp.amount = WISP_PUFFS * mouths.size()
	wisp.finished.connect(wisp.queue_free)
	add_child(wisp)
	wisp.emitting = true


func _process(delta: float) -> void:
	var is_moving: bool = false
	for mount: Mount in _shown(true) + _shown(false):
		if mount.elapsed < RETURN:
			mount.elapsed += delta
			is_moving = true
			_draw(mount)
	set_process(is_moving)


func _shown(to_larboard: bool) -> Array[Mount]:
	var count: int = 0
	for gun: int in _broadside:
		count += _broadside[gun]
	return (_larboard if to_larboard else _starboard).slice(0, count)


func _muzzle(mount: Mount) -> Vector3:
	var mouth: Vector3 = _deck_muzzle if mount.is_deck else _port_muzzle
	if mount.is_long:
		mouth.x *= LONG_STRETCH
	return mount.place * mouth


func _draw(mount: Mount) -> void:
	(_deck if mount.is_deck else _ports).set_instance_transform(mount.index, mount.pose())


func _add_drawing(scene: PackedScene) -> MultiMesh:
	var model: Node3D = scene.instantiate()
	var drawing := MultiMesh.new()
	drawing.transform_format = MultiMesh.TRANSFORM_3D
	drawing.mesh = (model.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D).mesh
	model.free()
	var instance := MultiMeshInstance3D.new()
	instance.multimesh = drawing
	instance.material_override = FactionModels.material_of(drawing.mesh)
	add_child(instance)
	return drawing


static func _muzzle_of(scene: PackedScene) -> Vector3:
	var model: Node3D = scene.instantiate()
	var place: Vector3 = ShipModels.places(model, "muzzle")[0]
	model.free()
	return place
