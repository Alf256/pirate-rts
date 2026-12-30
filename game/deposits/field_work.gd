class_name FieldWork
extends RefCounted
## Un champ de nourriture et ceux qui y vivent : où en est la pousse (`CropCycle`), les deux
## moitiés que l'on récolte, les plants que chacun écarte, et le chemin de la maison. Chaque
## `FieldHand` y choisit sa tâche. C'est un décor.

## Combien récoltent ensemble. Les autres continuent leur journée.
const REAPERS: int = 2
## La bande de terre battue entre les rangs et l'ouverture de la clôture.
const STRIP: float = 4.3
const STRIP_REACH: float = 2.8
## Place d'un billot et de son bois.
const BLOCK_ROOM: float = 1.0
const WOOD: Color = Color(0.40, 0.29, 0.18)
const SEED: Color = Color(0.93, 0.78, 0.4)
## Au-delà de ce que montre la caméra, ils s'arrêtent : personne ne les voit.
const REACH: float = 12.0

var cycle := CropCycle.new()
var is_wheat: bool
var halves: Array[CropHarvest]
var plants: FieldPlants
## Le milieu du champ sur la carte, et son quart de tour.
var center: Vector2
var turn: float
## Le chemin de la maison, ou null.
var path: FarmPath:
	set(value):
		if value != path:
			_drop_block()
		path = value

## Le nœud qui porte ce qu'ils posent au sol.
var _stage: Node3D
var _ground: Callable
var _places := PackedVector2Array()
var _is_seen: bool = true
var _block: Node3D
var _has_looked: bool = false


static func create(
	stage: Node3D, p_plants: FieldPlants, layout: int, p_center: Vector2, p_turn: float,
	ground: Callable
) -> FieldWork:
	var field := FieldWork.new()
	field._stage = stage
	field.plants = p_plants
	field.is_wheat = p_plants.is_wheat
	field.cycle.is_wheat = field.is_wheat
	field.halves = CropHarvest.halves(layout)
	field.center = p_center
	field.turn = p_turn
	field._ground = ground
	field._places.resize(FieldPlants.MOST_WALKERS)
	field._places.fill(Vector2.INF)
	p_plants.show_cycle(field.cycle)
	return field


## À chaque image.
func show() -> void:
	_is_seen = _is_on_screen()
	if not _is_seen:
		return
	for half: CropHarvest in halves:
		if is_wheat:
			half.seek(cycle.reaped())
		else:
			half.seek_pick(cycle.reaped())
	plants.show_cycle(cycle)
	plants.show_walkers(_places)


func is_seen() -> bool:
	return _is_seen


## D'un point du champ à la carte.
func at(spot: Vector2) -> Vector2:
	return center + spot.rotated(turn)


func on_ground(place: Vector2) -> Vector3:
	return MapSpace.to_scene(place) + Vector3.UP * maxf(_ground.call(place) as float, 0.0)


func leave_track(rank: int, place: Vector2) -> void:
	if rank < _places.size():
		_places[rank] = place


## Un endroit de la bande de terre, devant les rangs.
func beside_rows(share: float) -> Vector2:
	return at(Vector2(lerpf(-STRIP_REACH, STRIP_REACH, share), STRIP))


## Un endroit dans les rangs.
func among_rows(share: float) -> Vector2:
	var half: CropHarvest = halves[int(share * 2.0) % 2]
	var index: int = int(share * 20.0) % half.pass_count()
	return at(half.point(index, fposmod(share * 7.0, 1.0) * half.span(index)))


func way(from: Vector2, to: Vector2) -> PackedVector2Array:
	return [to] if path == null else path.between(from, to)


## Devant la porte de la maison, ou devant les rangs.
func door() -> Vector2:
	if path != null:
		var home: PackedVector2Array = path.from(beside_rows(0.5))
		if not home.is_empty():
			return home[-1]
	return beside_rows(0.0)


## Le billot où l'on fend du bois, au bord du chemin de la maison, ou null s'il manque de place.
func block() -> Node3D:
	if _block == null and not _has_looked and path != null:
		_has_looked = true
		var home: PackedVector2Array = path.from(beside_rows(0.5))
		for index: int in range(1, home.size()):
			var step: Vector2 = home[index] - home[index - 1]
			for share: float in [0.5, 0.3, 0.7]:
				for side: float in [1.4, -1.4]:
					var place: Vector2 = home[index - 1] + step * share + step.normalized().orthogonal() * side
					if _block == null and path.is_free(place, BLOCK_ROOM) and _is_outside(place):
						_raise_block(place, step.angle())
	return _block


## Une poignée de grains, que l'on jette à volonté.
func seeds() -> CPUParticles3D:
	var grain := SphereMesh.new()
	grain.radius = 0.014
	grain.height = 0.028
	grain.radial_segments = 6
	grain.rings = 3
	grain.material = _plain(SEED)
	var cast := CPUParticles3D.new()
	cast.mesh = grain
	cast.amount = 26
	cast.lifetime = 0.55
	cast.emitting = false
	cast.spread = 26.0
	cast.initial_velocity_min = 0.9
	cast.initial_velocity_max = 1.7
	cast.gravity = Vector3(0, -5, 0)
	cast.local_coords = false
	_stage.add_child(cast)
	return cast


## Hors des rangs, pour ne rien poser dans le champ.
func _is_outside(place: Vector2) -> bool:
	var spot: Vector2 = (place - center).rotated(-turn).abs()
	return spot.x > FarmGate.FENCE.x or spot.y > FarmGate.FENCE.y


func _raise_block(place: Vector2, angle: float) -> void:
	_block = Node3D.new()
	_stage.add_child(_block)
	_block.global_transform = Transform3D(Basis(Vector3.UP, -angle), on_ground(place))
	var paint: StandardMaterial3D = _plain(WOOD)
	for index: int in 8:
		var log_mesh := CylinderMesh.new()
		log_mesh.top_radius = 0.075 if index > 0 else 0.15
		log_mesh.bottom_radius = log_mesh.top_radius
		log_mesh.height = 0.4 if index > 0 else 0.24
		log_mesh.radial_segments = 10
		var piece := MeshInstance3D.new()
		piece.mesh = log_mesh
		piece.material_override = paint
		_block.add_child(piece)
		if index == 0:
			piece.position = Vector3.UP * 0.12
			continue
		# Quatre bûches, puis trois dessus.
		var row: int = int(index > 4)
		piece.position = Vector3(
			-0.25 + 0.16 * (index - 1 - row * 4) + 0.08 * row, 0.08 + 0.13 * row, 0.62
		)
		piece.rotation.x = PI / 2.0


func _drop_block() -> void:
	if _block != null and is_instance_valid(_block):
		_block.queue_free()
	_block = null
	_has_looked = false


static func _plain(color: Color) -> StandardMaterial3D:
	var paint := StandardMaterial3D.new()
	paint.albedo_color = color
	paint.roughness = 1.0
	return paint


func _is_on_screen() -> bool:
	var camera: Camera3D = _stage.get_viewport().get_camera_3d() if _stage.is_inside_tree() else null
	if camera == null:
		return true
	# De tout près, ni le milieu ni les coins ne sont à l'image : c'est le cercle du champ qui compte.
	var middle: Vector3 = on_ground(center)
	for side: Plane in camera.get_frustum():
		if side.distance_to(middle) > REACH:
			return false
	return true
