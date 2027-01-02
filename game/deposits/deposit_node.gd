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
## Les mêmes en style cartoon (`ArtStyle`). Les cultures sont des dessins (`CartoonPlants`).
const CARTOON_WILD_MODELS: Dictionary[int, PackedScene] = {
	Goods.STONE: preload("res://assets/models/cartoon_stone_wild.glb"),
	Goods.GOLD: preload("res://assets/models/cartoon_gold_wild.glb"),
	Goods.FURS: preload("res://assets/models/cartoon_furs_wild.glb"),
}
## La clôture d'un champ ou d'un camp entoure aussi la cour de sa maison, selon le côté où
## elle est : en face de l'ouverture, à gauche ou à droite.
const FENCES: Dictionary[int, PackedScene] = {
	2: preload("res://assets/models/farm_fence_back.glb"),
	1: preload("res://assets/models/farm_fence_left.glb"),
	3: preload("res://assets/models/farm_fence_right.glb"),
}
## Le potager, le bois et les meules de cette cour, tant qu'aucune extension ne prend leur place.
const YARDS: Dictionary[int, PackedScene] = {
	2: preload("res://assets/models/farm_yard_back.glb"),
	1: preload("res://assets/models/farm_yard_left.glb"),
	3: preload("res://assets/models/farm_yard_right.glb"),
}
## Devant une roche, elle n'entoure que la cour. Dès la première extension, `FarmFence` la remplace.
const ROCK_FENCE: PackedScene = preload("res://assets/models/farm_fence_rock.glb")
## Ce que les Indigènes bâtissent sur un gisement, d'un seul tenant : ni ferme, ni clôture.
## Celui d'une carrière s'adosse à la paroi.
const VILLAGE_CAMPS: Dictionary[int, PackedScene] = {
	Goods.FOOD: preload("res://assets/models/islander_gatherers_camp.glb"),
	Goods.FURS: preload("res://assets/models/islander_training_camp.glb"),
	Goods.STONE: preload("res://assets/models/islander_quarry.glb"),
}
## Leur ouverture regarde +X ; celle d'une exploitation, +Z.
const CAMP_TURN: float = -PI / 2.0
## Où leurs gens travaillent, et la porte de la hutte où ils dorment.
const CAMP_SPOTS: Dictionary[int, Vector2] = {
	Goods.FOOD: Vector2(-2.4, 4.2), Goods.FURS: Vector2(1.1, 3.4),
	Goods.STONE: Vector2(3.4, 2.7),
}
const CAMP_DOORS: Dictionary[int, Vector2] = {
	Goods.FOOD: Vector2(0.0, 0.5), Goods.FURS: Vector2(0.0, 0.7),
	Goods.STONE: Vector2(-2.2, 1.3),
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
var _is_village: bool = false
var _granary: Node3D
var _granary_level: int = 0
var _ghost: Node3D
var _ghost_house: FarmhouseNode
var _ground: Callable
var _workers: LabourersNode
var _workers_faction: int = -1
var _house: FarmhouseNode
var _harvest: CropHarvest
## Un champ de nourriture exploité : le maïs, ceux qui y vivent et l'avancée de la cargaison.
var _field: FieldWork
## Vrai quand sa pousse suit le compte à rebours de son propriétaire.
var _is_followed: bool = false
var _is_resting: bool = false
## Un camp de trappeurs exploité, et le troupeau d'à côté.
var _camp: TrapperCamp
var _roads: Array[PackedVector2Array] = []
var _herd: Herd
var _domain: FarmDomain
var _plants: MeshInstance3D
var _is_reaping: bool = false
## Le chemin du retour, refait quand la maison ou la clôture change.
var _path: FarmPath
## Le niveau de la maison et ce que ce chemin contourne.
var _path_state: Array = []
var _mill: YardExtensionNode
var _bakery: YardExtensionNode
var _wheat: WheatFieldNode
var _pickers: FieldCrew
var _level: int = 1
## Celle d'une exploitation sans extension, puis celle qui entoure tout le domaine.
var _fence: Node3D
var _fence_scene: PackedScene
var _wide_fence: FarmFence
## Vrai quand une autre clôture la remplace, le temps de placer une extension.
var _is_fence_covered: bool = false
var _dressing: Node3D
var _trails: FarmTrails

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
		state == OPENED and _goods == Goods.SPICES
	) else null
	_field = null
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
		_clear_granary()
		_dressing = null
		if _trails != null:
			_trails.queue_free()
			_trails = null
		if _wide_fence != null:
			_wide_fence.queue_free()
			_wide_fence = null
	for model: Node in _body.get_children():
		model.queue_free()
	var scene: PackedScene = WILD_MODELS[_goods]
	if ArtStyle.is_cartoon and CARTOON_WILD_MODELS.has(_goods):
		scene = CARTOON_WILD_MODELS[_goods]
	if state != WILD:
		scene = _opened_model() if state == OPENED else (
			FactionModels.VILLAGE_SITE if _is_village else WORKSITE_MODEL
		)
	var is_camp: bool = state == OPENED and _is_camp()
	var is_rooted: bool = _goods in Forest.FIELDS and state != WORKSITE and not is_camp
	_body.position.y = 0.0 if is_rooted else -SINK * _body.scale.y
	var is_drawn: bool = (
		state == WILD and ArtStyle.is_cartoon and CartoonPlants.WILD_CROPS.has(_goods)
	)
	var model: Node3D = (
		CartoonPlants.create_field(_goods) if is_drawn else FactionModels.create(scene)
	)
	if is_camp:
		model.rotation.y = CAMP_TURN
	_body.add_child(model)
	if state == WORKSITE and _is_village:
		# Son avancée ne se voit pas : une charpente dit qu'on bâtit.
		ConstructionStage.show_layers(model, 2)
	if _harvest != null:
		_plants = plants_of(model)
	elif _has_corn():
		_field = FieldWork.create(
			self, FieldPlants.plant_in(model, false, _layout), _layout, MapSpace.to_map(position),
			-_body.rotation.y, _ground
		)
		set_process(true)


func _has_corn() -> bool:
	return _state == OPENED and _goods == Goods.FOOD and not _is_camp()


## Où en est la cargaison de nourriture, de 0 à 1 (`CropCycle.share_of`), ou -1 si on n'en sait
## rien : c'est le champ d'un autre.
func show_growth(share: float) -> void:
	_is_followed = share >= 0.0
	if _field != null and _is_followed:
		_field.cycle.share = share


## Ses ouvriers, du camp de son propriétaire. Ils travaillent toute la journée, même quand la
## charrette est en route ou attend devant un dépôt plein. `is_rest` : c'est la nuit, ils
## rentrent chez eux. `hands` : combien ils sont.
func show_workers(
	faction: int, is_rest: bool = false, hands: int = LabourersNode.TEAM
) -> void:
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
		if _field != null:
			_workers.live_in(_field, 0)
		elif _goods == Goods.FURS and not _is_camp() and not ArtStyle.is_cartoon:
			_camp = TrapperCamp.create(self, MapSpace.to_map(_work_place()), _ground)
			_meet_camp()
			_workers.hunt_from(_camp)
	if _field != null:
		_field.path = _path
	if _camp != null:
		_meet_camp()
	_is_resting = is_rest
	if is_new or not (is_rest or _workers.is_away()):
		_send_to_work()
	if hands > 0:
		_workers.show_hands(mini(hands, LabourersNode.TEAM))
	if is_new and is_rest:
		_workers.settle()
	if is_rest:
		if not _workers.is_homeward():
			_workers.go_home(_way_home(), is_new)
	else:
		_workers.come_back()
	_show_reaping(_harvest != null and not is_rest and not _workers.is_away())
	if _harvest != null or _field != null:
		_show_pickers(faction, is_rest)
	if _wheat != null:
		_wheat.show_workers(faction, _level, is_rest, _path)


## Leur maison, leur clôture et leur troupeau du moment.
func _meet_camp() -> void:
	_camp.path = _path
	_camp.herd = _herd
	if _domain != null:
		_camp.enclose(_domain, _roads)
	if _herd != null:
		_herd.has_hunters = true


## Le troupeau de ce gisement de gibier.
func set_herd(herd: Herd) -> void:
	_herd = herd


## Dans un champ ou une plantation, un ouvrier de plus par niveau de la maison.
func _show_pickers(faction: int, is_rest: bool) -> void:
	if _pickers == null:
		_pickers = FieldCrew.new()
		add_child(_pickers)
		if _field != null:
			_pickers.settle_in(_field, LabourersNode.TEAM, _ground)
		else:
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
	if _field != null:
		_field.turn = turn


## Part du champ récoltée pendant ce tour.
func reaped() -> float:
	if _field != null:
		return _field.cycle.reaped()
	return 0.0 if _harvest == null else _harvest.reaped


## Sa maison, au milieu de cette cour, dans l'architecture de son propriétaire. À montrer
## après `show_turn`.
## `mill_level` : 0 tant que son moulin, ou son indigoterie, n'est pas bâti, et
## `bakery_level` de même. `site` : les travaux de la maison ou d'une extension, ou null.
## `domain` : où le joueur a posé ses extensions ; sans lui, elles sont à leur place habituelle.
## `roads` : les routes qui traversent la clôture. `turn` : quarts de tour de la maison.
func show_house(
	faction: int, level: int, yard: FarmYard, reserve_level: int = 0, mill_level: int = 0,
	bakery_level: int = 0, site: Worksite = null, domain: FarmDomain = null,
	roads: Array[PackedVector2Array] = [], turn: int = 0
) -> void:
	if _is_camp():
		_show_granary(domain if domain != null else FarmDomain.of_yard(
			MapSpace.to_map(position), yard, -_body.rotation.y, false
		), faction, reserve_level, site)
		return
	if _house == null:
		_house = FarmhouseNode.new()
		add_child(_house)
		_house.global_position = _on_ground(yard.place)
		_house.stand_in(yard, turn)
	var under_way: int = FarmExtension.NONE if site == null else site.extension
	var mill: int = FarmExtension.beside_house(_goods)
	var mill_site: Worksite = site if (
		mill_level == 0 and mill != FarmExtension.NONE and under_way == mill
	) else null
	var bakery_site: Worksite = site if (
		bakery_level == 0 and under_way == FarmExtension.BAKERY
	) else null
	var reserve_site: Worksite = site if (
		reserve_level == 0 and under_way == FarmExtension.RESERVE
	) else null
	# La clôture s'agrandit dès le début des travaux.
	if domain == null:
		domain = FarmDomain.of_yard(
			MapSpace.to_map(position), yard, -_body.rotation.y, _goods in Deposit.IN_THE_ROCK
		)
	var standing: Dictionary[int, bool] = {
		mill: mill_level > 0 or mill_site != null,
		FarmExtension.BAKERY: bakery_level > 0 or bakery_site != null,
		FarmExtension.RESERVE: reserve_level > 0 or reserve_site != null,
	}
	for extension: int in standing:
		if standing[extension]:
			domain.settle(extension)
	_enclose(yard, domain, roads)
	_roads = roads
	if _trails == null:
		_trails = FarmTrails.new()
		add_child(_trails)
		_trails.top_level = true
		_trails.global_transform = Transform3D.IDENTITY
	_trails.show_trails(domain, FarmTrails.home_in(yard, turn, faction), _ground)
	cover_fence(_is_fence_covered)
	_mill = _show_in_yard(_mill, mill, faction, mill_level, yard, domain, mill_site)
	_bakery = _show_in_yard(
		_bakery, FarmExtension.BAKERY, faction, bakery_level, yard, domain, bakery_site
	)
	_level = level
	var reserve: ExtensionSpot = domain.spot_of(FarmExtension.RESERVE)
	if reserve != null:
		_house.seat_reserve(_on_ground(reserve.place), ExtensionModels.yaw_of(
			reserve.extension, yard.outward, _house.rotation.y, reserve.turn
		))
	_show_wheat(yard if yard.has_wheat and mill_level > 0 else null)
	_house.show_house(faction, level, _goods, reserve_level)
	_house.show_reserve_site(_goods, -1.0 if reserve_site == null else reserve_site.progress())
	_show_works(site if [mill_site, bakery_site, reserve_site].count(null) == 3 else null)
	var state: Array = [level, bakery_level] + domain.spots.map(
		func(spot: ExtensionSpot) -> Vector3: return Vector3(spot.place.x, spot.place.y, spot.turn)
	)
	if _path == null or _path_state != state:
		_path = _find_path(faction, level, bakery_level, yard, domain)
		_path_state = state
		if _camp != null:
			_camp.forget_posts()
	_domain = domain


## La réserve d'un camp indigène, un petit grenier sur pilotis, bâti ou en chantier.
func _show_granary(domain: FarmDomain, faction: int, level: int, site: Worksite) -> void:
	var spot: ExtensionSpot = domain.spot_of(FarmExtension.RESERVE)
	var is_begun: bool = (
		level == 0 and site != null and site.extension == FarmExtension.RESERVE
	)
	if spot == null or (level == 0 and not is_begun):
		_clear_granary()
		return
	if _granary == null or level != _granary_level:
		_clear_granary()
		_granary_level = level
		# Son chantier est celui du camp dont il prend l'allure.
		var look: int = FactionLook.of(faction) if is_begun else faction
		_granary = (
			ExtensionSites.create(FarmExtension.RESERVE, look, _goods) if is_begun
			else ReserveModels.create(look, _goods, level)
		)
		add_child(_granary)
		ExtensionModels.seat(
			_granary, ReserveModels.scene(look, _goods), _on_ground(spot.place),
			_body.rotation.y + spot.turn * Building.TURN_ANGLE
		)
	if is_begun:
		ConstructionStage.show_layers(_granary, ConstructionStage.of(site.progress()))


func _clear_granary() -> void:
	if _granary != null:
		_granary.queue_free()
	_granary = null
	_granary_level = 0


## `to` : là où vise la guérite des coureurs des bois.
func fire_from_tower(to: Vector2) -> void:
	if _mill != null and _mill.level() > 0:
		_mill.fire(MapSpace.to_scene(to))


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
	node: YardExtensionNode, extension: int, faction: int, level: int, yard: FarmYard,
	domain: FarmDomain, site: Worksite
) -> YardExtensionNode:
	if level == 0 and site == null:
		if node != null:
			node.queue_free()
		return null
	var spot: ExtensionSpot = domain.spot_of(extension)
	if node == null:
		node = YardExtensionNode.new()
		add_child(node)
	node.global_position = _on_ground(spot.place)
	var yaw: float = ExtensionModels.yaw_of(
		extension, yard.outward, _house.rotation.y, spot.turn
	)
	if site != null:
		node.show_site(extension, faction, yaw, site.progress())
	else:
		node.show_extension(extension, faction, level, yaw)
	return node


## Une seule clôture : la maison, l'ouvrage et leurs extensions font une même ferme.
func _enclose(yard: FarmYard, domain: FarmDomain, roads: Array[PackedVector2Array]) -> void:
	_dress(yard, domain)
	if not domain.spots.is_empty():
		if _fence != null:
			_fence.queue_free()
			_fence = null
			_fence_scene = null
		if _wide_fence == null:
			_wide_fence = FarmFence.new()
			add_child(_wide_fence)
			_wide_fence.top_level = true
			_wide_fence.global_transform = Transform3D.IDENTITY
		_wide_fence.show_around(domain.outline(), domain.ways() + roads, _ground)
		return
	if _wide_fence != null:
		_wide_fence.queue_free()
		_wide_fence = null
	var scene: PackedScene = _fence_of(yard)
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


func _dress(yard: FarmYard, domain: FarmDomain) -> void:
	var is_dressed: bool = _goods not in Deposit.IN_THE_ROCK and domain.is_yard_clear()
	if is_dressed == (_dressing != null):
		return
	if is_dressed:
		_dressing = FactionModels.create(YARDS[_fence_side(yard)])
		_body.add_child(_dressing)
	else:
		_dressing.queue_free()
		_dressing = null


func _fence_of(yard: FarmYard) -> PackedScene:
	return ROCK_FENCE if _goods in Deposit.IN_THE_ROCK else FENCES[_fence_side(yard)]


func _fence_side(yard: FarmYard) -> int:
	var side: float = angle_difference(
		-_body.rotation.y, Vector2.DOWN.angle_to(yard.outward)
	)
	return posmod(roundi(side / (PI / 2.0)), 4)


## Un modèle posé là, sans son échelle : les plans au sol sont en unités de carte.
func _find_path(
	faction: int, level: int, bakery_level: int, yard: FarmYard, domain: FarmDomain
) -> FarmPath:
	var body := Transform3D(Basis(Vector3.UP, _body.rotation.y), position)
	var home := Transform3D(Basis(Vector3.UP, _house.rotation.y), _house.position + position)
	var pieces: Dictionary[PackedScene, Transform3D] = {
		_opened_model(): body,
		FarmhouseModels.house_scene(faction, level, _goods): home,
		FarmhouseModels.trade_scene(_goods, level): home,
	}
	var spots: Array[Vector2] = [MapSpace.to_map(position), yard.place]
	var blocks: Array[Vector3] = []
	if domain.spots.is_empty():
		pieces[_fence_of(yard)] = Transform3D(
			Basis(Vector3.UP, atan2(-yard.outward.x, -yard.outward.y)), home.origin
		) if _goods in Deposit.IN_THE_ROCK else body
	for spot: ExtensionSpot in domain.spots:
		if spot.extension == FarmExtension.BAKERY and bakery_level > 0:
			pieces[FarmhouseModels.bakery_scene(bakery_level)] = Transform3D(
				Basis(Vector3.UP, _bakery.rotation.y), _on_ground(spot.place)
			)
			spots.append(spot.place)
		else:
			blocks.append(Vector3(spot.place.x, spot.place.y, spot.radius() * 0.8))
	if _dressing != null:
		pieces[YARDS[_fence_side(yard)]] = body
	if yard.has_wheat and domain.has(FarmExtension.MILL):
		pieces[WheatFieldNode.MODEL] = Transform3D(body.basis, _on_ground(yard.wheat_place()))
		spots.append(yard.wheat_place())
	return FarmPath.across(pieces, spots, blocks)


func _way_home() -> Array[Vector3]:
	var way: Array[Vector3] = []
	if _is_camp():
		var door: Vector2 = CAMP_DOORS[_goods].rotated(-_body.rotation.y)
		return [_workers.position, _on_ground(MapSpace.to_map(position) + door)]
	if _path != null:
		for point: Vector2 in _path.from(MapSpace.to_map(_workers.position)):
			way.append(_on_ground(point))
	return way


## Son moulin ou son indigoterie, bâti ou en chantier, ou null.
func mill() -> YardExtensionNode:
	return _mill


func bakery() -> YardExtensionNode:
	return _bakery


func cover_fence(is_covered: bool) -> void:
	_is_fence_covered = is_covered
	for fence: Node3D in [_fence, _wide_fence, _trails]:
		if fence != null:
			fence.visible = not is_covered


## La clôture de tout le domaine, ou null sans extension.
func wide_fence() -> FarmFence:
	return _wide_fence


## Les chemins de terre jusqu'à ses extensions, ou null.
func trails() -> FarmTrails:
	return _trails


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


## Son maïs, ou null.
func field() -> FieldWork:
	return _field


func _send_to_work() -> void:
	if _field != null or _camp != null:
		return
	var direction: Vector2 = TO_GAME if _goods == Goods.FURS else TO_WORK
	if _harvest != null:
		direction = _harvest.heading()
	elif _goods in Deposit.IN_THE_ROCK and _layout == 1 and not _is_camp():
		# L'ouvrage y est en miroir.
		direction.x = -direction.x
	# Dans leur camp de dressage, les ouistitis apprennent le marteau.
	var is_training: bool = _goods == Goods.FURS and _is_camp()
	_workers.show_work(
		_work_place(), (TO_WORK if is_training else direction).rotated(-_body.rotation.y),
		Goods.NONE if is_training else _goods
	)


func _work_place() -> Vector3:
	var spot: Vector2
	if _is_camp():
		spot = CAMP_SPOTS[_goods]
	elif _field != null:
		spot = _field.halves[0].stand
	else:
		spot = _harvest.stand if _harvest != null else DepositLayouts.WORK_SPOTS[_goods][_layout]
	return _on_ground(MapSpace.to_map(position) + spot.rotated(-_body.rotation.y))


func _show_reaping(is_reaping: bool) -> void:
	_is_reaping = is_reaping
	set_process(_is_reaping or is_choice() or _field != null)


## Les plants que l'on récolte dans ce modèle.
static func plants_of(model: Node3D) -> MeshInstance3D:
	for mesh: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		if mesh.mesh.surface_get_material(0).resource_name == CROPS:
			return mesh
	return null


func _on_ground(place: Vector2) -> Vector3:
	return MapSpace.to_scene(place) + Vector3.UP * maxf(_ground.call(place) as float, 0.0)


func _dismiss_workers() -> void:
	if _camp != null:
		_camp.call_off()
		_camp = null
		if _herd != null:
			_herd.has_hunters = false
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
		if _goods == Goods.FOOD and not _is_camp():
			FieldPlants.plant_in(_ghost, false, _layout).show_grown()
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
		if _ghost_house != null:
			_ghost_house.queue_free()
			_ghost_house = null
		set_process(_is_reaping or _field != null)


## La maison telle qu'elle se dressera, pendant ce choix.
func show_choice_house(faction: int, yard: FarmYard, turn: int) -> void:
	if _ghost_house == null:
		_ghost_house = FarmhouseNode.new()
		add_child(_ghost_house)
		_ghost_house.global_position = _on_ground(yard.place)
		_ghost_house.show_house(faction, 1, _goods)
		for mesh: GeometryInstance3D in _ghost_house.find_children("*", "GeometryInstance3D", true, false):
			mesh.transparency = GHOST
	_ghost_house.stand_in(yard, turn)


func choice_house() -> FarmhouseNode:
	return _ghost_house


func is_choice() -> bool:
	return _ghost != null


func _process(delta: float) -> void:
	if _is_reaping:
		_harvest.advance(delta)
		_send_to_work()
		_plants.set_instance_shader_parameter(&"reaped", _harvest.reaped)
	if _field != null:
		if not _is_followed and not _is_resting:
			_field.cycle.advance(delta)
		_field.show()
		if _wheat != null:
			_wheat.show_share(_field.cycle.share)
	if not is_choice():
		return
	var beat: float = sin(Time.get_ticks_msec() / 1000.0 * CHOICE_BEAT)
	_ring.scale = Vector3.ONE * (1.0 + CHOICE_SWELL * beat)
