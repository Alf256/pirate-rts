class_name AmbienceDisplay
extends Node3D
## Dessine l'ambiance du moment sous le brouillard de guerre. Elle ne lit que l'heure, le vent
## et la carte : jamais les navires.

const BREEZE: Shader = preload("res://game/ambience/breeze.gdshader")
const LEAF: Shader = preload("res://game/ambience/leaf.gdshader")
const FIREFLY: Shader = preload("res://game/ambience/firefly.gdshader")
const LEAVES: int = 170
const BREEZES: int = 34
const RIBBON_STEPS: int = 20
const SWARMS: int = 2400
const SWARM_SIZE: int = 4
## Chemin du vent en une seconde.
const PACE: float = 9.0
## Hauteur de vue pour laquelle feuilles et rubans ont leur taille vraie, et largeur du carré
## qui se répète, en hauteurs de vue.
const CLOSE_VIEW: float = 60.0
const TILE: float = 3.2
## Vue de loin, on ne distingue plus les lucioles.
const FIREFLY_VIEW: float = 130.0
const MIST_BRIGHT: Color = Color(0.93, 0.92, 0.9)
## Part de la teinte du ciel que la brume perd.
const MIST_GREY: float = 0.6
const EVERYWHERE := AABB(Vector3.ONE * -9000.0, Vector3.ONE * 18000.0)

## Ce qui est montré en ce moment.
var ambience := Ambience.new()

var _balance: Balance
var _time: float = 0.0
var _sky_seed: int = 0
var _drift: Vector2 = Vector2.ZERO
var _map: SeaMap
var _felled: Dictionary[int, bool]
var _environment: Environment

@onready var _veil: MeshInstance3D = $Veil
@onready var _veil_material: ShaderMaterial = _veil.material_override
@onready var _leaves: MultiMeshInstance3D = _scatter(LEAF, QuadMesh.new(), LEAVES)
@onready var _breezes: MultiMeshInstance3D = _scatter(BREEZE, _ribbon(), BREEZES)
@onready var _fireflies: MultiMeshInstance3D = _scatter(FIREFLY, QuadMesh.new(), 0)


## `felled` : arbres abattus, tenu à jour par `MapDisplay`.
func setup(map: SeaMap, felled: Dictionary[int, bool], environment: Environment) -> void:
	_map = map
	_felled = felled
	_environment = environment


func show_view(view: PlayerView) -> void:
	_balance = view.balance()
	_time = view.time
	_sky_seed = view.sky_seed


func _process(delta: float) -> void:
	if _balance == null:
		return
	_time += delta
	# Le vent tourne : le chemin s'ajoute, sinon tout le motif sauterait avec lui.
	_drift += StormWind.sea_way() * PACE * delta
	show_ambience(Ambience.at(_balance, _time, _sky_seed))


func show_ambience(shown: Ambience) -> void:
	ambience = shown
	_veil.visible = shown.mist > 0.0 or shown.shower > 0.0 or shown.clouds > 0.0
	if _veil.visible:
		_show_veil()
	var camera: Camera3D = get_viewport().get_camera_3d()
	_leaves.visible = shown.gust > 0.0 and camera != null
	_breezes.visible = _leaves.visible
	if _leaves.visible:
		_show_gust(camera)
	var had_fireflies: bool = _fireflies.visible
	_fireflies.visible = (
		shown.fireflies > 0.0 and camera != null and camera.size < FIREFLY_VIEW
	)
	if _fireflies.visible:
		if not had_fireflies:
			_place_fireflies()
		_material_of(_fireflies).set_shader_parameter(&"strength", shown.fireflies)


func _show_veil() -> void:
	for force: StringName in [&"mist", &"shower", &"clouds", &"mist_place", &"shower_place"]:
		_veil_material.set_shader_parameter(force, ambience.get(force))
	_veil_material.set_shader_parameter(&"drift", _drift)
	# La brume prend la teinte du ciel : blanche, elle luirait dans la nuit.
	var sky: Color = _environment.ambient_light_color
	sky = sky.lerp(Color.WHITE * sky.get_luminance(), MIST_GREY)
	_veil_material.set_shader_parameter(
		&"mist_color", MIST_BRIGHT * sky * minf(_environment.ambient_light_energy + 0.15, 1.0)
	)


func _show_gust(camera: Camera3D) -> void:
	# Le carré change de taille par paliers : rien ne glisse pendant le zoom.
	var step: float = pow(2.0, maxf(roundf(log(camera.size / CLOSE_VIEW) / log(2.0)), 0.0))
	var middle: Vector2 = Vector2.ZERO
	if camera is MatchCamera:
		middle = (camera as MatchCamera).center()
	var ground: float = maxf(_map.height_at(middle), 0.0)
	for node: MultiMeshInstance3D in [_leaves, _breezes]:
		var material: ShaderMaterial = _material_of(node)
		material.set_shader_parameter(&"strength", ambience.gust)
		material.set_shader_parameter(&"tile", CLOSE_VIEW * TILE * step)
		material.set_shader_parameter(&"size", sqrt(step))
		material.set_shader_parameter(&"drift", _drift)
		material.set_shader_parameter(&"center", Vector3(middle.x, ground, middle.y))


## Chaque nuit, près d'arbres encore debout, les mêmes chez tous.
func _place_fireflies() -> void:
	var forest: Forest = _map.forest()
	var places: Array[Vector3] = []
	var gap: int = maxi(forest.size() / SWARMS, 1)
	var random := RandomNumberGenerator.new()
	random.seed = _sky_seed
	for tree: int in range(0, forest.size(), gap):
		if _felled.has(tree):
			continue
		var root: Vector3 = forest.place_of(tree).origin
		for _firefly: int in SWARM_SIZE:
			var away: Vector2 = Vector2.from_angle(random.randf() * TAU) * random.randf_range(1.5, 6.0)
			places.append(root + Vector3(away.x, random.randf_range(2.5, 9.0), away.y))
	var swarm: MultiMesh = _fireflies.multimesh
	swarm.instance_count = places.size()
	for index: int in places.size():
		swarm.set_instance_transform(index, Transform3D(Basis.IDENTITY, places[index]))
		swarm.set_instance_custom_data(index, _dice(random))


func _scatter(shader: Shader, mesh: Mesh, count: int) -> MultiMeshInstance3D:
	var node := MultiMeshInstance3D.new()
	var material := ShaderMaterial.new()
	material.shader = shader
	material.render_priority = SeaSpray.UNDER_FOG
	node.material_override = material
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.custom_aabb = EVERYWHERE
	node.visible = false
	node.multimesh = MultiMesh.new()
	node.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	node.multimesh.use_custom_data = true
	node.multimesh.mesh = mesh
	node.multimesh.instance_count = count
	var random := RandomNumberGenerator.new()
	random.seed = count
	for index: int in count:
		node.multimesh.set_instance_transform(index, Transform3D.IDENTITY)
		node.multimesh.set_instance_custom_data(index, _dice(random))
	add_child(node)
	return node


static func _ribbon() -> QuadMesh:
	var mesh := QuadMesh.new()
	mesh.subdivide_width = RIBBON_STEPS
	return mesh


static func _dice(random: RandomNumberGenerator) -> Color:
	return Color(random.randf(), random.randf(), random.randf(), random.randf())


static func _material_of(node: MultiMeshInstance3D) -> ShaderMaterial:
	return node.material_override
