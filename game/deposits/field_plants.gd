class_name FieldPlants
extends Node3D
## Les plants d'un champ de nourriture, dans les rangs de sa disposition (`CropHarvest`). Ils
## sortent de terre, mûrissent et tombent devant les récolteurs, comme le dit `CropCycle`.

const CORN: PackedScene = preload("res://assets/models/corn_plants.glb")
const WHEAT: PackedScene = preload("res://assets/models/wheat_plants.glb")
const SHEAF: PackedScene = preload("res://assets/models/wheat_sheaf.glb")
const SHADER: Shader = preload("res://game/deposits/field_plants.gdshader")
## Rangs dans un passage, écart entre deux plants d'un rang, et taille des plants.
const CORN_ROWS: int = 4
const CORN_STEP: float = 0.4
const CORN_SIZE: float = 0.85
const WHEAT_ROWS: int = 7
const WHEAT_STEP: float = 0.19
const WHEAT_SIZE: float = 0.9
## Une gerbe reste derrière les moissonneurs à chaque pas de cette longueur.
const SHEAF_STEP: float = 2.3
## Vus de loin, moins de plants suffisent : largeur de la vue où l'on commence, celle où l'on
## finit, et la part qu'on garde.
const NEAR: float = 24.0
const FAR: float = 70.0
const FEWEST: float = 0.35
## Autant de places que dans le shader.
const MOST_WALKERS: int = 8
const GIRTH: float = 0.42

var is_wheat: bool

var _paint := ShaderMaterial.new()
var _straw: ShaderMaterial
var _clumps: Array[MultiMeshInstance3D] = []


## Les plante dans ce modèle de champ, qui sera mis à l'échelle d'un gisement.
static func plant_in(model: Node3D, wheat: bool, layout: int = 0) -> FieldPlants:
	var plants := FieldPlants.new()
	plants.is_wheat = wheat
	plants.scale = Vector3.ONE / ModelScale.DEPOSIT
	plants._sow(layout)
	model.add_child(plants)
	return plants


## Mûr, tel qu'on le montre avant de le bâtir.
func show_grown() -> void:
	_set_all(&"growth", 1.0)
	_set_all(&"gold", 1.0)


func show_cycle(cycle: CropCycle) -> void:
	_paint.set_shader_parameter(&"growth", cycle.growth())
	_paint.set_shader_parameter(&"gold", cycle.gold())
	_paint.set_shader_parameter(&"reaped", cycle.reaped())
	if _straw != null:
		_straw.set_shader_parameter(&"reaped", cycle.reaped() if cycle.is_ripe() else 1.0)
		_straw.set_shader_parameter(&"growth", cycle.sheaves())


## Ils écartent les plants en passant. Leurs places sur la carte.
func show_walkers(places: PackedVector2Array) -> void:
	var spots := PackedVector4Array()
	for index: int in MOST_WALKERS:
		spots.append(
			Vector4(places[index].x, places[index].y, GIRTH, 0.0) if index < places.size() and places[index].is_finite()
			else Vector4.ZERO
		)
	_paint.set_shader_parameter(&"walkers", spots)


## La hauteur d'un plant mûr.
func height() -> float:
	var tallest: float = 0.0
	for clump: MultiMeshInstance3D in _clumps:
		tallest = maxf(tallest, clump.multimesh.mesh.get_aabb().end.y)
	return tallest * (WHEAT_SIZE if is_wheat else CORN_SIZE)


func _process(_delta: float) -> void:
	var camera: Camera3D = get_viewport().get_camera_3d()
	if camera == null:
		return
	var part: float = lerpf(1.0, FEWEST, clampf(inverse_lerp(NEAR, FAR, camera.size), 0.0, 1.0))
	for clump: MultiMeshInstance3D in _clumps:
		clump.multimesh.visible_instance_count = ceili(clump.multimesh.instance_count * part)


func _set_all(parameter: StringName, value: float) -> void:
	_paint.set_shader_parameter(parameter, value)


func _sow(layout: int) -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = 5 + layout
	_paint.shader = SHADER
	_paint.set_shader_parameter(&"is_wheat", is_wheat)
	var count: int = WHEAT_ROWS if is_wheat else CORN_ROWS
	var step: float = WHEAT_STEP if is_wheat else CORN_STEP
	var size: float = WHEAT_SIZE if is_wheat else CORN_SIZE
	var places: Array[Transform3D] = []
	var moments: Array[Color] = []
	var piles: Array[Transform3D] = []
	var dates: Array[Color] = []
	for route: CropHarvest in CropHarvest.halves(layout):
		for index: int in route.pass_count():
			var span: float = route.span(index)
			var way: Vector2 = route.heading_of(index)
			for row: int in count:
				var aside: float = ((row + 0.5) / count - 0.5) * CropHarvest.PASS_WIDTH
				for stop: int in int(span / step) + 1:
					var spot: Vector2 = route.point(index, stop * step) + way.orthogonal() * aside
					spot += Vector2(dice.randf_range(-0.05, 0.05), dice.randf_range(-0.05, 0.05))
					places.append(_stand(spot, dice.randf() * TAU, size * dice.randf_range(0.9, 1.06)))
					var date: float = route.moment(index, stop * step)
					if not is_wheat:
						date = route.pick_moment(index, stop * step, int(row >= count / 2), dice.randf())
					moments.append(Color(
						date, dice.randf(), dice.randf_range(0.9, 1.08), 0.0
					))
			if is_wheat:
				for stop: int in int(span / SHEAF_STEP):
					var along: float = (stop + 0.5) * SHEAF_STEP
					piles.append(_stand(
						route.point(index, along) + way.orthogonal() * dice.randf_range(-0.7, 0.7),
						dice.randf() * TAU, dice.randf_range(0.9, 1.1)
					))
					dates.append(Color(route.moment(index, along + 0.6), 0.0, 1.0, 0.0))
	# Dans le désordre : vu de loin, il en manque un peu partout.
	var order: Array = range(places.size())
	for index: int in range(order.size() - 1, 0, -1):
		var other: int = dice.randi() % (index + 1)
		var kept: int = order[index]
		order[index] = order[other]
		order[other] = kept
	var meshes: Array[Mesh] = _meshes_of(WHEAT if is_wheat else CORN)
	for kind: int in meshes.size():
		var own: Array = order.filter(func(index: int) -> bool: return index % meshes.size() == kind)
		_clumps.append(_gather(meshes[kind], own.map(func(index: int) -> Transform3D: return places[index]),
			own.map(func(index: int) -> Color: return moments[index]), _paint))
	if is_wheat:
		_straw = ShaderMaterial.new()
		_straw.shader = SHADER
		_straw.set_shader_parameter(&"is_sheaf", true)
		_gather(_meshes_of(SHEAF)[0], piles, dates, _straw)


func _gather(mesh: Mesh, places: Array, moments: Array, paint: ShaderMaterial) -> MultiMeshInstance3D:
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_custom_data = true
	many.mesh = mesh
	many.instance_count = places.size()
	for index: int in places.size():
		many.set_instance_transform(index, places[index])
		many.set_instance_custom_data(index, moments[index])
	var clump := MultiMeshInstance3D.new()
	clump.multimesh = many
	clump.material_override = paint
	add_child(clump)
	return clump


static func _stand(spot: Vector2, turn: float, size: float) -> Transform3D:
	return Transform3D(
		Basis(Vector3.UP, turn).scaled(Vector3.ONE * size), Vector3(spot.x, -0.02, spot.y)
	)


static func _meshes_of(scene: PackedScene) -> Array[Mesh]:
	var model: Node = scene.instantiate()
	var found: Array[Mesh] = []
	for part: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		found.append(part.mesh)
	model.free()
	return found
