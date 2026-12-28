class_name AmbienceDisplay
extends Node3D
## Dessine l'ambiance du moment sous le brouillard de guerre. Elle ne lit que l'heure, le vent
## et la carte : jamais les navires.

const FIREFLY: Shader = preload("res://game/ambience/firefly.gdshader")
const TREES_PER_FIREFLY: int = 5
## Chemin du vent en une seconde.
const PACE: float = 9.0
## Rayon où l'on cherche des arbres, en hauteurs de vue, et le plus petit.
const FIREFLY_REACH: float = 1.3
const NEAREST_REACH: float = 70.0
## Vue de loin, on ne distingue plus les lucioles.
const FIREFLY_VIEW: float = 130.0
const MIST_BRIGHT: Color = Color(0.93, 0.92, 0.9)
## Part de la teinte du ciel que la brume perd.
const MIST_GREY: float = 0.6

## Ce qui est montré en ce moment.
var ambience := Ambience.new()

var _balance: Balance
var _time: float = 0.0
var _sky_seed: int = 0
var _drift: Vector2 = Vector2.ZERO
var _map: SeaMap
var _felled: Dictionary[int, bool]
var _environment: Environment
## Endroit où les lucioles sont posées en ce moment.
var _lit_center: Vector2 = Vector2.INF
var _lit_reach: float = 0.0

@onready var _veil: MeshInstance3D = $Veil
@onready var _veil_material: ShaderMaterial = _veil.material_override
@onready var _fireflies: MultiMeshInstance3D = _create_fireflies()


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
	_veil.visible = shown.mist > 0.0 or shown.shower > 0.0
	if _veil.visible:
		_show_veil()
	var camera := get_viewport().get_camera_3d() as MatchCamera
	_fireflies.visible = shown.fireflies > 0.0 and camera != null and camera.size < FIREFLY_VIEW
	if _fireflies.visible:
		_show_fireflies(camera)


func _show_veil() -> void:
	for force: StringName in [&"mist", &"shower", &"mist_place", &"shower_place"]:
		_veil_material.set_shader_parameter(force, ambience.get(force))
	_veil_material.set_shader_parameter(&"drift", _drift)
	# La brume prend la teinte du ciel : blanche, elle luirait dans la nuit.
	var sky: Color = _environment.ambient_light_color
	sky = sky.lerp(Color.WHITE * sky.get_luminance(), MIST_GREY)
	_veil_material.set_shader_parameter(
		&"mist_color", MIST_BRIGHT * sky * minf(_environment.ambient_light_energy + 0.15, 1.0)
	)


func _show_fireflies(camera: MatchCamera) -> void:
	(_fireflies.material_override as ShaderMaterial).set_shader_parameter(
		&"strength", ambience.fireflies
	)
	# Un sommet se voit bien au-dessus de son pied : on cherche plus large que l'écran.
	var reach: float = maxf(camera.size * FIREFLY_REACH, NEAREST_REACH)
	if (
		reach > _lit_reach or reach < _lit_reach * 0.4
		or camera.center().distance_to(_lit_center) > _lit_reach * 0.25
	):
		_place_fireflies(camera.center(), reach * 1.25)


## Près d'arbres encore debout, autour de ce qu'on regarde. Chacune garde sa place : elle tient
## à son arbre, pas à la vue.
func _place_fireflies(center: Vector2, reach: float) -> void:
	_lit_center = center
	_lit_reach = reach
	var forest: Forest = _map.forest()
	var trees: PackedInt32Array = []
	for tree: int in forest.near(center, reach):
		if tree % TREES_PER_FIREFLY == 0 and not _felled.has(tree):
			trees.append(tree)
	var swarm: MultiMesh = _fireflies.multimesh
	swarm.instance_count = trees.size()
	var random := RandomNumberGenerator.new()
	for index: int in trees.size():
		random.seed = trees[index]
		var away: Vector2 = Vector2.from_angle(random.randf() * TAU) * random.randf_range(1.5, 6.0)
		var root: Vector3 = forest.place_of(trees[index]).origin
		swarm.set_instance_transform(index, Transform3D(
			Basis.IDENTITY, root + Vector3(away.x, random.randf_range(3.0, 9.5), away.y)
		))
		swarm.set_instance_custom_data(
			index, Color(random.randf(), random.randf(), random.randf(), random.randf())
		)


func _create_fireflies() -> MultiMeshInstance3D:
	var node := MultiMeshInstance3D.new()
	var material := ShaderMaterial.new()
	material.shader = FIREFLY
	material.render_priority = SeaSpray.UNDER_FOG
	node.material_override = material
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.visible = false
	node.multimesh = MultiMesh.new()
	node.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	node.multimesh.use_custom_data = true
	node.multimesh.mesh = QuadMesh.new()
	add_child(node)
	return node
