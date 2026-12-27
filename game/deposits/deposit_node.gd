class_name DepositNode
extends Node3D
## Gisement posé sur une île : sauvage, puis en chantier, puis exploité. Un
## cercle fin l'entoure quand un port sélectionné peut l'exploiter.

enum { WILD, WORKSITE, OPENED }

const WILD_MODELS: Dictionary[int, PackedScene] = {
	Goods.FOOD: preload("res://assets/models/field_wild.glb"),
	Goods.STONE: preload("res://assets/v3/models/stone_wild.glb"),
	Goods.SPICES: preload("res://assets/models/plantation_wild.glb"),
	Goods.GOLD: preload("res://assets/v3/models/gold_wild.glb"),
	Goods.FURS: preload("res://assets/v3/models/furs_wild.glb"),
}
## La clôture d'un champ ou d'un camp entoure aussi la cour de sa maison, selon le côté où
## elle est : en face de l'ouverture, à gauche ou à droite.
const FENCES: Dictionary[int, PackedScene] = {
	2: preload("res://assets/models/farm_fence_back.glb"),
	1: preload("res://assets/models/farm_fence_left.glb"),
	3: preload("res://assets/models/farm_fence_right.glb"),
}
## Avec un moulin, elle s'agrandit de son côté (`FarmYard.mill_side`).
const MILL_FENCES: Dictionary[int, Dictionary] = {
	2: {
		-1: preload("res://assets/models/farm_fence_back_1.glb"),
		1: preload("res://assets/models/farm_fence_back_2.glb"),
	},
	1: {
		-1: preload("res://assets/models/farm_fence_left_1.glb"),
		1: preload("res://assets/models/farm_fence_left_2.glb"),
	},
	3: {
		-1: preload("res://assets/models/farm_fence_right_1.glb"),
		1: preload("res://assets/models/farm_fence_right_2.glb"),
	},
}
## Devant une roche, elle n'entoure que la cour.
const ROCK_FENCE: PackedScene = preload("res://assets/models/farm_fence_rock.glb")
## Avec une indigoterie, de même.
const WORKS_FENCES: Dictionary[int, PackedScene] = {
	-1: preload("res://assets/models/farm_fence_rock_1.glb"),
	1: preload("res://assets/models/farm_fence_rock_2.glb"),
}
## Ce que les Indigènes bâtissent sur un gisement, d'un seul tenant : ni ferme, ni clôture.
## Leur carrière garde l'allure des autres.
const VILLAGE_CAMPS: Dictionary[int, PackedScene] = {
	Goods.FOOD: preload("res://assets/models/islander_gatherers_camp.glb"),
	Goods.FURS: preload("res://assets/models/islander_hunters_camp.glb"),
}
## Leur ouverture regarde +X ; celle d'une exploitation, +Z.
const CAMP_TURN: float = -PI / 2.0
## Où leurs gens travaillent, et la porte de la hutte où ils dorment.
const CAMP_SPOTS: Dictionary[int, Vector2] = {
	Goods.FOOD: Vector2(-0.9, 1.5), Goods.FURS: Vector2(1.1, 3.4),
}
const CAMP_DOORS: Dictionary[int, Vector2] = {
	Goods.FOOD: Vector2(0.0, 0.5), Goods.FURS: Vector2(0.0, 0.7),
}
const WORKSITE_MODEL: PackedScene = preload("res://assets/v3/models/worksite.glb")
## Enfonce le socle d'herbe des modèles : le vrai sol de l'île passe par-dessus. Un champ
## n'en a pas, il pousse dans ce sol.
const SINK: float = 0.12
## Ils font face à l'ouvrage, un peu de côté pour qu'on voie leur geste. Les
## chasseurs visent hors du camp.
const TO_WORK: Vector2 = Vector2(0.75, -0.66)
const TO_GAME: Vector2 = Vector2(1.0, 0.3)
## Au plus près du modèle, et assez fin pour ne pas prendre toute la place.
const RING_RADIUS: float = 7.8
const RING_WIDTH: float = 0.22
const RING_COLOR: Color = Color(1.0, 0.86, 0.45, 0.75)
## Pendant que le joueur choisit où bâtir, l'exploitation se devine dans un anneau vert
## qui bat.
const CHOICE_WIDTH: float = 0.7
const CHOICE_BEAT: float = 4.0
const CHOICE_SWELL: float = 0.05
const GHOST: float = 0.4
## Matériau des plants que l'on récolte.
const CROPS: String = "crops"
const WORKERS_SCENE: PackedScene = preload("res://game/labourers/labourers_node.tscn")

var _goods: int
## Une des dispositions de `DepositLayouts`.
var _layout: int = 0
var _state: int = -1
var _is_village: bool = false
var _granary: Node3D
var _granary_level: int = 0
var _ghost: Node3D
var _ground: Callable
var _workers: LabourersNode
var _workers_faction: int = -1
var _house: FarmhouseNode
var _harvest: CropHarvest
var _plants: MeshInstance3D
var _is_reaping: bool = false
## Le chemin du retour, refait quand la maison ou la clôture change.
var _path: FarmPath
## Niveaux de la maison et de la réserve que ce chemin contourne, puis 1 avec un moulin.
var _path_levels: Array[int] = []
var _mill: MillNode
var _fence: Node3D
var _fence_scene: PackedScene

@onready var _body: Node3D = $Body
@onready var _ring: RangeRing = $Ring


func _ready() -> void:
	_body.scale = Vector3.ONE * ModelScale.DEPOSIT
	_ring.show_range(RING_RADIUS, RING_COLOR, RING_WIDTH)
	set_process(false)


## `ground` donne la hauteur du sol en un point de la carte.
func setup(ground: Callable) -> void:
	_ground = ground


func show_deposit(deposit: Deposit, p_layout: int = 0) -> void:
	_goods = deposit.goods
	_layout = p_layout
	if deposit.rock != Vector2.ZERO:
		# Le dos de la carrière touche la paroi.
		_body.rotation.y = atan2(-deposit.rock.x, -deposit.rock.y)
	show_state(WILD)


## Le camp de qui l'exploite, à dire avant `show_state`.
func set_village(is_village: bool) -> void:
	if is_village == _is_village:
		return
	show_state(WILD)
	_is_village = is_village


func _is_camp() -> bool:
	return _is_village and VILLAGE_CAMPS.has(_goods)


func show_state(state: int) -> void:
	if state == _state:
		return
	_state = state
	_harvest = CropHarvest.create(_layout) if (
		state == OPENED and _goods in Forest.FIELDS and not _is_camp()
	) else null
	_plants = null
	if state != OPENED:
		_show_reaping(false)
		_dismiss_workers()
		if _house != null:
			_house.queue_free()
			_house = null
			_path = null
		if _mill != null:
			_mill.queue_free()
			_mill = null
		_fence = null
		_fence_scene = null
		if _granary != null:
			_granary.queue_free()
			_granary = null
			_granary_level = 0
	for model: Node in _body.get_children():
		model.queue_free()
	var scene: PackedScene = WILD_MODELS[_goods]
	if state != WILD:
		scene = _opened_model() if state == OPENED else WORKSITE_MODEL
	var is_camp: bool = state == OPENED and _is_camp()
	var is_rooted: bool = _goods in Forest.FIELDS and state != WORKSITE and not is_camp
	_body.position.y = 0.0 if is_rooted else -SINK * _body.scale.y
	var model: Node3D = FactionModels.create(scene)
	if is_camp:
		model.rotation.y = CAMP_TURN
	_body.add_child(model)
	if _harvest != null:
		_plants = _plants_of(model)


## Ses ouvriers, du camp de son propriétaire. Ils travaillent toute la journée, même quand la
## charrette est en route ou attend devant un dépôt plein. `is_rest` : c'est la nuit, ils
## rentrent chez eux.
func show_workers(faction: int, is_rest: bool = false) -> void:
	var is_new: bool = faction != _workers_faction
	if is_new:
		_dismiss_workers()
		_workers = WORKERS_SCENE.instantiate()
		_workers.has_lantern = false
		add_child(_workers)
		_workers.top_level = true
		_workers.set_faction(faction)
		_workers_faction = faction
		_workers.position = _work_place()
	if is_new or not (is_rest or _workers.is_away()):
		_send_to_work()
	if is_new and is_rest:
		_workers.settle()
	if is_rest:
		_workers.go_home(_way_home(), is_new)
	else:
		_workers.come_back()
	_show_reaping(_harvest != null and not is_rest and not _workers.is_away())


## Un quart de tour ou plus : l'ouverture d'une exploitation sans paroi regarde son port.
func show_turn(turn: float) -> void:
	_body.rotation.y = -turn


## Part du champ récoltée pendant ce tour.
func reaped() -> float:
	return 0.0 if _harvest == null else _harvest.reaped


## Sa maison, au milieu de cette cour, dans l'architecture de son propriétaire. À montrer
## après `show_turn`.
## `mill_level` : 0 tant que son moulin, ou son indigoterie, n'est pas bâti.
func show_house(
	faction: int, level: int, yard: FarmYard, reserve_level: int = 0, mill_level: int = 0
) -> void:
	if _is_camp():
		_show_granary(yard, reserve_level)
		return
	if _house == null:
		_house = FarmhouseNode.new()
		add_child(_house)
		_house.global_position = _on_ground(yard.place)
		_house.stand_in(yard)
	_enclose(yard, mill_level > 0)
	_show_mill(faction, mill_level, yard)
	_house.show_house(faction, level, _goods, reserve_level)
	var levels: Array[int] = [level, reserve_level, mini(mill_level, 1)]
	if _path == null or _path_levels != levels:
		_path = _find_path(faction, levels, yard)
		_path_levels = levels


## La réserve d'un camp indigène, un petit grenier sur pilotis dans sa cour.
func _show_granary(yard: FarmYard, level: int) -> void:
	if level == _granary_level:
		return
	_granary_level = level
	if _granary != null:
		_granary.queue_free()
	_granary = ReserveModels.create_granary(level)
	add_child(_granary)
	_granary.global_position = _on_ground(yard.place)
	_granary.rotation.y = MapSpace.to_yaw((-yard.outward).angle())


func _show_mill(faction: int, level: int, yard: FarmYard) -> void:
	if level == 0:
		return
	if _mill == null:
		_mill = MillNode.new()
		add_child(_mill)
		_mill.global_position = _on_ground(yard.mill_place())
	_mill.show_mill(_goods, faction, level, yard.outward)


## Une seule clôture : la maison et l'ouvrage font une même ferme.
func _enclose(yard: FarmYard, has_mill: bool) -> void:
	var scene: PackedScene = _fence_of(yard, has_mill)
	if scene == _fence_scene:
		return
	if _fence != null:
		_fence.queue_free()
	_fence_scene = scene
	_fence = FactionModels.create(scene)
	_body.add_child(_fence)
	if _goods in Deposit.IN_THE_ROCK:
		# Sans l'échelle du gisement.
		_fence.top_level = true
		_fence.transform = Transform3D(
			Basis(Vector3.UP, atan2(-yard.outward.x, -yard.outward.y)), _on_ground(yard.place)
		)


func _fence_of(yard: FarmYard, has_mill: bool) -> PackedScene:
	if _goods in Deposit.IN_THE_ROCK:
		return WORKS_FENCES[yard.mill_side] if has_mill else ROCK_FENCE
	var side: int = _fence_side(yard)
	return MILL_FENCES[side][yard.mill_side] if has_mill else FENCES[side]


func _fence_side(yard: FarmYard) -> int:
	var side: float = angle_difference(
		-_body.rotation.y, Vector2.DOWN.angle_to(yard.outward)
	)
	return posmod(roundi(side / (PI / 2.0)), 4)


## Un modèle posé là, sans son échelle : les plans au sol sont en unités de carte.
func _find_path(faction: int, levels: Array[int], yard: FarmYard) -> FarmPath:
	var body := Transform3D(Basis(Vector3.UP, _body.rotation.y), position)
	var home := Transform3D(Basis(Vector3.UP, _house.rotation.y), _house.position + position)
	var pieces: Dictionary[PackedScene, Transform3D] = {
		_opened_model(): body,
		FarmhouseModels.house_scene(faction, levels[0]): home,
		FarmhouseModels.trade_scene(_goods, levels[0]): home,
	}
	if levels[1] > 0:
		pieces[ReserveModels.scene(faction, _goods)] = home
	if _goods in Deposit.IN_THE_ROCK:
		pieces[_fence_of(yard, levels[2] > 0)] = Transform3D(
			Basis(Vector3.UP, atan2(-yard.outward.x, -yard.outward.y)), home.origin
		)
	else:
		pieces[_fence_of(yard, levels[2] > 0)] = body
	var spots: Array[Vector2] = [MapSpace.to_map(position), yard.place]
	return FarmPath.across(pieces, spots)


func _way_home() -> Array[Vector3]:
	var way: Array[Vector3] = []
	if _is_camp():
		var door: Vector2 = CAMP_DOORS[_goods].rotated(-_body.rotation.y)
		return [_workers.position, _on_ground(MapSpace.to_map(position) + door)]
	if _path != null:
		for point: Vector2 in _path.from(MapSpace.to_map(_workers.position)):
			way.append(_on_ground(point))
	return way


func house() -> FarmhouseNode:
	return _house


func workers() -> LabourersNode:
	return _workers


func _send_to_work() -> void:
	var direction: Vector2 = TO_GAME if _goods == Goods.FURS else TO_WORK
	if _harvest != null:
		direction = _harvest.heading()
	elif _goods in Deposit.IN_THE_ROCK and _layout == 1:
		# L'ouvrage y est en miroir.
		direction.x = -direction.x
	_workers.show_work(_work_place(), direction.rotated(-_body.rotation.y), _goods)


func _work_place() -> Vector3:
	var spot: Vector2
	if _is_camp():
		spot = CAMP_SPOTS[_goods]
	else:
		spot = _harvest.stand if _harvest != null else DepositLayouts.WORK_SPOTS[_goods][_layout]
	return _on_ground(MapSpace.to_map(position) + spot.rotated(-_body.rotation.y))


func _show_reaping(is_reaping: bool) -> void:
	_is_reaping = is_reaping
	set_process(_is_reaping or is_choice())


static func _plants_of(model: Node3D) -> MeshInstance3D:
	for mesh: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		if mesh.mesh.surface_get_material(0).resource_name == CROPS:
			return mesh
	return null


func _on_ground(place: Vector2) -> Vector3:
	return MapSpace.to_scene(place) + Vector3.UP * maxf(_ground.call(place) as float, 0.0)


func _dismiss_workers() -> void:
	if _workers != null:
		_workers.queue_free()
		_workers = null
		_workers_faction = -1


func layout() -> int:
	return _layout


func _opened_model() -> PackedScene:
	if _is_camp():
		return VILLAGE_CAMPS[_goods]
	return DepositLayouts.MODELS[_goods][_layout]


func state() -> int:
	return _state


func show_in_range(is_in_range: bool) -> void:
	_ring.visible = is_in_range


## Allume ce gisement parmi ceux où le joueur peut bâtir.
func show_choice(is_choice: bool) -> void:
	if is_choice == (_ghost != null):
		return
	_body.visible = not is_choice
	if is_choice:
		_ring.show_range(RING_RADIUS, BuildingPlacement.FREE, CHOICE_WIDTH)
		_ghost = FactionModels.create(_opened_model())
		_ghost.transform = _body.transform
		if _is_camp():
			_ghost.rotate_object_local(Vector3.UP, CAMP_TURN)
		for mesh: GeometryInstance3D in _ghost.find_children("*", "GeometryInstance3D", true, false):
			mesh.transparency = GHOST
		add_child(_ghost)
		set_process(true)
	else:
		_ring.show_range(RING_RADIUS, RING_COLOR, RING_WIDTH)
		_ring.scale = Vector3.ONE
		_ghost.queue_free()
		_ghost = null
		set_process(_is_reaping)


func is_choice() -> bool:
	return _ghost != null


func _process(delta: float) -> void:
	if _is_reaping:
		_harvest.advance(delta)
		_send_to_work()
		_plants.set_instance_shader_parameter(&"reaped", _harvest.reaped)
	if not is_choice():
		return
	var beat: float = sin(Time.get_ticks_msec() / 1000.0 * CHOICE_BEAT)
	_ring.scale = Vector3.ONE * (1.0 + CHOICE_SWELL * beat)
