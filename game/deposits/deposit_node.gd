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
## Avec un moulin, elle s'agrandit de son côté (`FarmYard.mill_side`) et, à l'opposé, entoure le
## champ de blé et la place d'une boulangerie. Le blé n'est jamais du côté de l'ouverture
## (`FarmYard.taken_sides`).
const MILL_FENCES: Dictionary[int, Dictionary] = {
	2: {
		-1: preload("res://assets/models/farm_fence_back_1.glb"),
		1: preload("res://assets/models/farm_fence_back_2.glb"),
	},
	1: {1: preload("res://assets/models/farm_fence_left_2.glb")},
	3: {-1: preload("res://assets/models/farm_fence_right_1.glb")},
}
## Devant une roche, elle n'entoure que la cour.
const ROCK_FENCE: PackedScene = preload("res://assets/models/farm_fence_rock.glb")
## Avec une indigoterie, de même.
const WORKS_FENCES: Dictionary[int, PackedScene] = {
	-1: preload("res://assets/models/farm_fence_rock_1.glb"),
	1: preload("res://assets/models/farm_fence_rock_2.glb"),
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
## Dans un champ, ceux que chaque niveau ajoute cueillent à la main, à un demi-tour des
## faucheurs.
const PICKERS_START: float = 0.5
## Matériau des plants que l'on récolte.
const CROPS: String = "crops"
const WORKERS_SCENE: PackedScene = preload("res://game/labourers/labourers_node.tscn")

var _goods: int
## Une des dispositions de `DepositLayouts`.
var _layout: int = 0
var _state: int = -1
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
## Niveaux de la maison et de la réserve que ce chemin contourne, puis 1 avec un moulin, et le
## niveau de la boulangerie.
var _path_levels: Array[int] = []
var _mill: YardExtensionNode
var _bakery: YardExtensionNode
var _wheat: WheatFieldNode
var _pickers: FieldCrew
var _level: int = 1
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


func show_state(state: int) -> void:
	if state == _state:
		return
	_state = state
	_harvest = CropHarvest.create(_layout) if state == OPENED and _goods in Forest.FIELDS else null
	_plants = null
	if _pickers != null:
		_pickers.queue_free()
		_pickers = null
	if state != OPENED:
		_level = 1
		_show_wheat(null)
		_show_reaping(false)
		_dismiss_workers()
		if _house != null:
			_house.queue_free()
			_house = null
			_path = null
		if _mill != null:
			_mill.queue_free()
			_mill = null
		if _bakery != null:
			_bakery.queue_free()
			_bakery = null
		_fence = null
		_fence_scene = null
	for model: Node in _body.get_children():
		model.queue_free()
	var scene: PackedScene = WILD_MODELS[_goods]
	if state != WILD:
		scene = _opened_model() if state == OPENED else WORKSITE_MODEL
	var is_rooted: bool = _goods in Forest.FIELDS and state != WORKSITE
	_body.position.y = 0.0 if is_rooted else -SINK * _body.scale.y
	var model: Node3D = FactionModels.create(scene)
	_body.add_child(model)
	if _harvest != null:
		_plants = plants_of(model)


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
	if _harvest != null:
		_show_pickers(faction, is_rest)
	if _wheat != null:
		_wheat.show_workers(faction, _level, is_rest, _path)


## Dans un champ ou une plantation, un ouvrier de plus par niveau de la maison.
func _show_pickers(faction: int, is_rest: bool) -> void:
	if _pickers == null:
		_pickers = FieldCrew.new()
		add_child(_pickers)
		_pickers.setup(
			_layout, Goods.SPICES, PICKERS_START, MapSpace.to_map(position), -_body.rotation.y, _ground
		)
	_pickers.show_crew(faction, _level - 1, is_rest, _path)


## `yard` : sa cour quand son moulin est bâti, ou null.
func _show_wheat(yard: FarmYard) -> void:
	if (yard != null) == (_wheat != null):
		return
	if yard == null:
		_wheat.queue_free()
		_wheat = null
		return
	_wheat = WheatFieldNode.new()
	add_child(_wheat)
	_wheat.global_position = _on_ground(yard.wheat_place())
	_wheat.setup(yard.wheat_place(), -_body.rotation.y, _ground)


## Un quart de tour ou plus : l'ouverture d'une exploitation sans paroi regarde son port.
func show_turn(turn: float) -> void:
	_body.rotation.y = -turn


## Part du champ récoltée pendant ce tour.
func reaped() -> float:
	return 0.0 if _harvest == null else _harvest.reaped


## Sa maison, au milieu de cette cour, dans l'architecture de son propriétaire. À montrer
## après `show_turn`.
## `mill_level` : 0 tant que son moulin, ou son indigoterie, n'est pas bâti, et
## `bakery_level` de même. `site` : les travaux de la maison ou d'une extension, ou null.
func show_house(
	faction: int, level: int, yard: FarmYard, reserve_level: int = 0, mill_level: int = 0,
	bakery_level: int = 0, site: Worksite = null
) -> void:
	if _house == null:
		_house = FarmhouseNode.new()
		add_child(_house)
		_house.global_position = _on_ground(yard.place)
		_house.stand_in(yard)
	var under_way: int = FarmExtension.NONE if site == null else site.extension
	var mill: int = FarmExtension.in_yard(_goods)
	var mill_site: Worksite = site if (
		mill_level == 0 and mill != FarmExtension.NONE and under_way == mill
	) else null
	var bakery_site: Worksite = site if (
		bakery_level == 0 and under_way == FarmExtension.BAKERY
	) else null
	var reserve_site: Worksite = site if (
		reserve_level == 0 and under_way == FarmExtension.RESERVE
	) else null
	# La cour s'agrandit dès le début des travaux.
	var has_mill: bool = mill_level > 0 or mill_site != null
	var has_bakery: bool = bakery_level > 0 or bakery_site != null
	_enclose(yard, has_mill)
	_mill = _show_in_yard(_mill, mill, faction, mill_level, yard, mill_site)
	_bakery = _show_in_yard(
		_bakery, FarmExtension.BAKERY, faction, bakery_level, yard, bakery_site
	)
	_level = level
	_show_wheat(yard if yard.has_wheat and mill_level > 0 else null)
	_house.show_house(faction, level, _goods, reserve_level)
	_house.show_reserve_site(_goods, -1.0 if reserve_site == null else reserve_site.progress())
	_show_works(site if [mill_site, bakery_site, reserve_site].count(null) == 3 else null)
	var levels: Array[int] = [
		level, 1 if reserve_site != null else reserve_level, int(has_mill),
		maxi(bakery_level, int(has_bakery))
	]
	if _path == null or _path_levels != levels:
		_path = _find_path(faction, levels, yard)
		_path_levels = levels


## Les améliorations de ce qui est déjà bâti.
func _show_works(site: Worksite) -> void:
	var progress: float = -1.0 if site == null else site.progress()
	var improved: int = FarmExtension.NONE if site == null else site.extension
	var is_house: bool = improved in [FarmExtension.NONE, FarmExtension.RESERVE]
	if _mill != null and _mill.level() > 0:
		_mill.show_works(
			-1.0 if is_house or improved == FarmExtension.BAKERY else progress
		)
	if _bakery != null and _bakery.level() > 0:
		_bakery.show_works(progress if improved == FarmExtension.BAKERY else -1.0)
	_house.show_works(
		_goods, improved == FarmExtension.RESERVE, progress if is_house else -1.0
	)


## `node` : celui de cette extension, ou null tant qu'elle n'y est pas. Rend celui qui reste.
func _show_in_yard(
	node: YardExtensionNode, extension: int, faction: int, level: int, yard: FarmYard, site: Worksite
) -> YardExtensionNode:
	if level == 0 and site == null:
		if node != null:
			node.queue_free()
		return null
	if node == null:
		node = YardExtensionNode.new()
		add_child(node)
		node.global_position = _on_ground(
			yard.bakery_place() if extension == FarmExtension.BAKERY else yard.mill_place()
		)
	if site != null:
		node.show_site(extension, faction, yard.outward, site.progress())
	else:
		node.show_extension(extension, faction, level, yard.outward)
	return node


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
	if levels[3] > 0:
		pieces[FarmhouseModels.bakery_scene(levels[3])] = Transform3D(
			Basis(Vector3.UP, FarmhouseNode.turn_in(yard.outward)),
			_on_ground(yard.bakery_place())
		)
	var spots: Array[Vector2] = [MapSpace.to_map(position), yard.place]
	if yard.has_wheat and levels[2] > 0:
		pieces[WheatFieldNode.MODEL] = Transform3D(body.basis, _on_ground(yard.wheat_place()))
		spots.append(yard.wheat_place())
	return FarmPath.across(pieces, spots)


func _way_home() -> Array[Vector3]:
	var way: Array[Vector3] = []
	if _path != null:
		for point: Vector2 in _path.from(MapSpace.to_map(_workers.position)):
			way.append(_on_ground(point))
	return way


## Son moulin ou son indigoterie, bâti ou en chantier, ou null.
func mill() -> YardExtensionNode:
	return _mill


func bakery() -> YardExtensionNode:
	return _bakery


## Le blé de son moulin, ou null.
func wheat() -> WheatFieldNode:
	return _wheat


## Les cueilleurs que les niveaux ajoutent dans les rangs, ou null.
func pickers() -> FieldCrew:
	return _pickers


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
	var spot: Vector2 = _harvest.stand if _harvest != null else DepositLayouts.WORK_SPOTS[_goods][_layout]
	return _on_ground(MapSpace.to_map(position) + spot.rotated(-_body.rotation.y))


func _show_reaping(is_reaping: bool) -> void:
	_is_reaping = is_reaping
	set_process(_is_reaping or is_choice())


## Les plants que l'on récolte dans ce modèle.
static func plants_of(model: Node3D) -> MeshInstance3D:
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
