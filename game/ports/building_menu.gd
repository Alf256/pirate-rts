class_name BuildingMenu
extends Control
## Menu en cercle autour d'un bâtiment, d'une exploitation ou d'un chantier du joueur, ouvert
## par un clic dessus : l'améliorer, lui ajouter une réserve ou un moulin, le réparer, arrêter
## ou relancer un atelier, allumer ou éteindre un phare, fabriquer des canons et des boulets. Au
## centre, son nom, son niveau, son effet et ses travaux. Il suit l'ouvrage quand la carte bouge,
## sans jamais sortir de l'écran. Une taverne a le sien (`BarracksMenu`), et le Fort est dans
## celui du port.

signal selected(port_id: int)
signal order_given(order: Order)
## Une extension à bâtir : le joueur choisit d'abord sa place.
signal extension_wanted(order: Order)
## La Tour dont le menu est ouvert, à ce niveau : 0 en chantier, -1 si ce n'est pas une Tour.
signal tower_shown(balance: Balance, place: Vector2, turn: int, level: int)

## Ce qu'un clic peut désigner : ses endroits, chacun avec le rayon où il se touche.
class Target:
	extends RefCounted
	var port_id: int
	var goods: int = Goods.NONE
	var place: Vector2
	var spots: Dictionary[Vector2, float] = {}


## Le bouton d'un ouvrage encore en chantier : il ne fait rien.
const WORKS: StringName = &"works"
const MARGIN: float = 8.0
const FADE_TIME: float = 0.15
## Distance où un clic désigne une exploitation, puis sa maison ou un bâtiment.
const FIELD_RADIUS: float = 7.0
const HOUSE_RADIUS: float = 3.6
## Hauteurs où un clic touche un ouvrage : son pied, ses murs et son toit.
const HEIGHTS: Array[float] = [0.0, 1.5, 3.0]
## Autour de son milieu, un port passe avant les ailes qui le touchent.
const PORT_RADIUS: float = 4.8
## Le cercle vise le milieu de l'ouvrage.
const MIDDLE: float = 2.0

## Hauteur de la barre du haut, que le menu ne couvre pas.
var top: float = 0.0

var _map: SeaMap
var _ground: Callable
var _view: PlayerView
var _port_id: int = 0
## Ressource du gisement ouvert, ou NONE pour un bâtiment, et place de l'ouvrage.
var _goods: int = Goods.NONE
var _place: Vector2

@onready var _wheel: Control = %Wheel
@onready var _actions: ActionRing = %Actions
@onready var _title: Label = %BuildingTitle
@onready var _level: Label = %BuildingLevel
@onready var _effect: Label = %BuildingEffect
@onready var _works: Label = %BuildingWorks
@onready var _progress: ProgressBar = %BuildingProgress


func _ready() -> void:
	_actions.order_given.connect(_give)


func _give(order: Order) -> void:
	var port: Port = _view.ports.get(order.target_id)
	if port != null and order.type in FarmExtensionSystem.EXTENSIONS:
		var index: int = -1 if _is_farm() else port.building_at(_place)
		if FarmExtension.level_of(
			port, FarmExtensionSystem.EXTENSIONS[order.type],
			_goods if index < 0 else Building.HARVESTS[port.buildings[index]], index
		) == 0:
			extension_wanted.emit(order)
			return
	order_given.emit(order)


## `ground` donne la hauteur du sol en un point de la carte.
func setup(map: SeaMap, ground: Callable) -> void:
	_map = map
	_ground = ground


func show_view(view: PlayerView) -> void:
	_view = view
	if _port_id != 0 and not _is_standing():
		# Prise ou détruite.
		close()
	_refresh()


func close() -> void:
	_open(0, Goods.NONE, Vector2.ZERO)


func port_id() -> int:
	return _port_id


func button_for(key: StringName) -> ActionButton:
	return _actions.button_for(key)


func _process(_delta: float) -> void:
	if visible:
		_follow()


func _unhandled_input(event: InputEvent) -> void:
	if _port_id != 0 and event.is_action_pressed(&"ui_cancel"):
		close()
		get_viewport().set_input_as_handled()
		return
	# Le clic n'est pas retenu : le menu du port et la sélection se ferment d'eux-mêmes.
	var click := event as InputEventMouseButton
	if click == null or not click.pressed or click.button_index != MOUSE_BUTTON_LEFT:
		return
	if _view == null or _map == null or click.shift_pressed:
		return
	var target: Target = _target_at(click.position)
	if target == null:
		close()
	else:
		_open(target.port_id, target.goods, target.place)


## Vrai si le pointeur désigne un ouvrage de ce menu : le port voisin ne s'ouvre pas.
func is_under(pointer: Vector2) -> bool:
	return _view != null and _map != null and _target_at(pointer) != null


## L'ouvrage du joueur le plus près du pointeur, ou null.
func _target_at(pointer: Vector2) -> Target:
	var camera: Camera3D = get_viewport().get_camera_3d()
	var ground: Variant = MapSpace.under_pointer(camera, pointer)
	if ground != null and BarracksMenu.port_at(_view, ground as Vector2) != 0:
		return null
	var origin: Vector3 = camera.project_ray_origin(pointer)
	var direction: Vector3 = camera.project_ray_normal(pointer)
	var gap_to: Callable = func(place: Vector2, height: float) -> float:
		return (_on_ground(place) + Vector3.UP * height - origin).cross(direction).length()
	var best: Target = null
	var best_share: float = 1.0
	for port: Port in _view.own_ports():
		if gap_to.call(port.position, 0.0) <= PORT_RADIUS or (
			ground != null and PortPanel.is_on_fort(port, ground as Vector2)
		):
			return null
		for target: Target in _targets_of(port):
			for spot: Vector2 in target.spots:
				for height: float in HEIGHTS:
					var share: float = gap_to.call(spot, height) / target.spots[spot]
					if share <= best_share:
						best = target
						best_share = share
	return best


## Tout ce que ce port a bâti ou bâtit, sauf ce qui a un autre menu.
func _targets_of(port: Port) -> Array[Target]:
	var targets: Array[Target] = []
	for index: int in port.buildings.size():
		if not Building.is_barracks(port.buildings[index]):
			targets.append(_building_target(port, port.buildings[index], port.building_places[index]))
	for goods: int in port.harvestable:
		if goods in port.opened:
			targets.append(_farm_target(port, goods))
	for site: Worksite in _view.worksites_of(port.id):
		if site.kind == Worksite.Kind.BUILDING and site.building != Building.FORT:
			targets.append(_building_target(port, site.building, site.place))
		elif site.kind == Worksite.Kind.EXPLOITATION:
			targets.append(_farm_target(port, site.goods))
	return targets


## Une aile du port se désigne sur toute sa longueur.
func _building_target(port: Port, building: int, place: Vector2) -> Target:
	var target := Target.new()
	target.port_id = port.id
	target.place = place
	target.spots[place] = HOUSE_RADIUS
	var wing: PortWing = PortExtension.wing_at(_map, building, place)
	if wing != null:
		for spot: Vector2 in wing.spine():
			target.spots[spot] = HOUSE_RADIUS
	var index: int = port.building_at(place)
	if Building.is_exploitation(building) and index >= 0:
		_add_extensions(target, FarmDomain.of_building(
			_view.balance(), _map, port, _view.worksites_of(port.id), index
		))
	return target


## Ses extensions se touchent aussi, où que le joueur les ait posées.
func _add_extensions(target: Target, domain: FarmDomain) -> void:
	for spot: ExtensionSpot in domain.spots:
		target.spots[spot.place] = HOUSE_RADIUS


func _farm_target(port: Port, goods: int) -> Target:
	var deposit: Deposit = _deposit(port, goods)
	var target := Target.new()
	target.port_id = port.id
	target.goods = goods
	target.place = deposit.position
	target.spots[deposit.position] = FIELD_RADIUS
	target.spots[_map.farmhouse_place(deposit)] = HOUSE_RADIUS
	_add_extensions(target, FarmDomain.of_farm(
		_view.balance(), _map, port, _view.worksites_of(port.id), deposit
	))
	return target


func _open(port_id: int, goods: int, place: Vector2) -> void:
	if port_id == _port_id and goods == _goods and place == _place:
		return
	_port_id = port_id
	_goods = goods
	_place = place
	visible = port_id != 0
	_refresh()
	if visible:
		_follow()
		modulate.a = 0.0
		create_tween().tween_property(self, ^"modulate:a", 1.0, FADE_TIME)
	selected.emit(port_id)


## Vrai tant que l'ouvrage ou son chantier est là et appartient au joueur.
func _is_standing() -> bool:
	var port: Port = _view.ports.get(_port_id)
	return port != null and port.owner_id == _view.player_id and (
		_is_built(port) or _site() != null
	)


## Champ, carrière, mine, plantation ou trappeurs. Une scierie ou une cabane
## de pêcheur est un bâtiment.
func _is_farm() -> bool:
	return _goods != Goods.NONE


func _is_built(port: Port) -> bool:
	if _is_farm():
		return _goods in port.opened and _goods in port.harvestable
	return port.building_at(_place) >= 0


## Travaux en cours sur cet ouvrage, ou null.
func _site() -> Worksite:
	for site: Worksite in _view.worksites_of(_port_id):
		if site.goods == _goods if _is_farm() else site.place.is_equal_approx(_place):
			return site
	return null


func _refresh() -> void:
	if _port_id == 0 or _view == null:
		tower_shown.emit(null, Vector2.ZERO, 0, -1)
		return
	var port: Port = _view.ports[_port_id]
	var site: Worksite = _site()
	_show_tower(port, site)
	_show_works(port, site)
	if not _is_built(port):
		_show_site(port, site)
	elif _is_farm():
		_show_farm(port, -1)
	elif Building.is_exploitation(port.buildings[port.building_at(_place)]):
		_show_farm(port, port.building_at(_place))
	else:
		_show_building(port, port.building_at(_place))


func _show_tower(port: Port, site: Worksite) -> void:
	var index: int = -1 if _is_farm() else port.building_at(_place)
	if index >= 0 and port.buildings[index] == Building.TOWER:
		tower_shown.emit(
			_view.balance(), _place, port.building_turns[index], port.building_levels[index]
		)
	elif index < 0 and site != null and site.building == Building.TOWER:
		tower_shown.emit(_view.balance(), _place, site.turn, 0)
	else:
		tower_shown.emit(null, Vector2.ZERO, 0, -1)


func _show_works(port: Port, site: Worksite) -> void:
	var lines: PackedStringArray = []
	var index: int = -1 if _is_farm() else port.building_at(_place)
	if index >= 0 and Building.PRODUCTS.has(port.buildings[index]):
		var product: int = Building.PRODUCTS[port.buildings[index]]
		lines.append("%s : %s" % [
			GoodsNames.NAMES[product], RefiningRow.describe(product, port, _view)
		])
	if index >= 0 and port.buildings[index] == Building.SHIPYARD:
		var guns: String = BuildingActions.describe_guns(_view.balance(), port)
		if not guns.is_empty():
			lines.append(guns)
	if site != null:
		lines.append(WorksitesPanel.works_text(site, port, _view.players[port.owner_id].faction))
		_progress.value = site.progress()
	_works.text = "\n".join(lines)
	_works.visible = not lines.is_empty()
	_progress.visible = site != null


## Rien n'est encore debout : l'effet qu'il aura, et ses travaux.
func _show_site(port: Port, site: Worksite) -> void:
	var faction: int = _view.faction_of(port.owner_id)
	var goods: int = _goods if _is_farm() else Building.HARVESTS.get(site.building, Goods.NONE)
	_title.text = (
		Deposit.title(goods, faction) if _is_farm()
		else Building.title(site.building, faction)
	)
	_level.text = "En chantier"
	_effect.text = (
		ExploitationActions.training_text(_view.balance())
		if _is_farm() and Deposit.is_training_camp(goods, faction)
		else ExploitationActions.cadence(_view.balance(), port, goods, 1) if goods != Goods.NONE
		else BuildingActions.describe_level(_view, site.building, 1)
	)
	var action := BarAction.create(
		WORKS, "Chantier",
		Portraits.exploitation(goods, faction) if _is_farm()
			else Portraits.building(site.building, faction),
		"Il s'améliorera une fois bâti", null
	)
	action.note = "en travaux"
	action.refusal = PortActions.UNDER_WAY
	_actions.show_actions([action] as Array[BarAction])


func _show_building(port: Port, index: int) -> void:
	var building: int = port.buildings[index]
	var level: int = port.building_levels[index]
	_title.text = Building.title(building, _view.faction_of(port.owner_id))
	_level.text = "Niveau %d sur %d" % [level, Balance.MAX_LEVEL]
	_effect.text = BuildingActions.describe_level(_view, building, level)
	var actions: Array[BarAction] = [BuildingActions.upgrade_of(_view, port, index)]
	if port.damage_of(index) > 0.0:
		actions.append(BuildingActions.repair(_view, port, index))
	if Building.PRODUCTS.has(building):
		actions.append(BuildingActions.switch(port, Building.PRODUCTS[building]))
	if building == Building.SHIPYARD:
		for item: int in GunType.of_faction(_view.players[_view.player_id].faction) + Ammo.ALL:
			actions.append(BuildingActions.forge(_view, port, item))
	if Building.is_lighthouse(building):
		actions.append(BuildingActions.switch_light(_view, port))
	_actions.show_actions(actions)


## `index` : rang de la scierie ou de la cabane de pêcheur, ou -1 pour un gisement.
func _show_farm(port: Port, index: int) -> void:
	var faction: int = _view.faction_of(port.owner_id)
	var level: int = port.opened_level(_goods) if index < 0 else port.building_levels[index]
	var building: int = Building.NONE if index < 0 else port.buildings[index]
	var goods: int = _goods if index < 0 else Building.HARVESTS[building]
	_title.text = (
		Deposit.title(goods, faction) if index < 0 else Building.title(building, faction)
	)
	_level.text = "Niveau %d sur %d" % [level, Balance.MAX_LEVEL] if (
		building == Building.FISHING_HUT
	) else "%s, niveau %d sur %d" % [Farmhouse.title(level), level, Balance.MAX_LEVEL]
	_effect.text = ExploitationActions.cadence(
		_view.balance(), port, goods, level,
		FarmExtension.speed_level(port, goods, index)
	)
	# Ses exploitations n'ont pas de niveaux, sauf celles qu'un autre camp a améliorées et son
	# camp de dressage. Elles ont les ouistitis qu'il leur attribue.
	var is_camp: bool = index < 0 and Deposit.is_training_camp(goods, faction)
	var is_plain: bool = faction == Faction.ISLANDER and not is_camp
	var cart: FarmCart = (
		_view.farm_cart_for(port, goods) if index < 0 else _view.farm_cart_at(_place)
	)
	if is_camp:
		_level.text = "Niveau %d sur %d" % [level, Balance.MAX_LEVEL]
		_effect.text = ExploitationActions.describe_training(_view, port)
	elif is_plain:
		_level.text = "Niveau %d" % level if level > 1 else ""
		_effect.text = ExploitationActions.describe_hands(_view, port, goods, level, cart)
	var wait: float = DayCycle.time_to_work(_view.balance(), _view.time)
	if wait > 0.0:
		_effect.text = "Arrêt de nuit, reprise dans %s" % Countdown.text(wait)
		if is_plain:
			_effect.text += "\nOuistitis : %d sur %d" % [
				0 if cart == null else cart.hands, _view.balance().marmosets_at_most
			]
	_effect.text += ExploitationActions.describe_reserve(_view, port, goods, index)
	var actions: Array[BarAction] = []
	if is_plain:
		if cart != null:
			actions.append(ExploitationActions.recall(_view, cart))
			actions.append(ExploitationActions.assign(_view, cart))
	elif index < 0:
		actions.append(ExploitationActions.upgrade(_view, port, _goods))
	else:
		actions.append(ExploitationActions.upgrade_building(_view, port, index))
	for extension: int in FarmExtension.NAMES:
		if FarmExtension.is_allowed(extension, goods, index) and FarmExtension.is_known_by(
			faction, extension
		) and (
			FarmExtension.is_unlocked(_view.balance(), _view.player_id, extension)
			or FarmExtension.level_of(port, extension, goods, index) > 0
		):
			actions.append(ExploitationActions.extend(_view, port, goods, index, extension))
	if index >= 0:
		if port.damage_of(index) > 0.0:
			actions.append(BuildingActions.repair(_view, port, index))
		if building == Building.FISHING_HUT:
			_effect.text += "\n" + ExploitationActions.describe_boat(_view, port)
			if FishingSystem.has_boat_yard(_view.balance(), port) and (
				not _view.ships.has(port.boat_id)
			):
				actions.append(ExploitationActions.rebuild_boat(_view, port))
	_actions.show_actions(actions)


func _deposit(port: Port, goods: int) -> Deposit:
	return _map.deposit_for(port.position, _view.balance().harvest_range, goods)


func _on_ground(place: Vector2) -> Vector3:
	return MapSpace.to_scene(place) + Vector3.UP * maxf(_ground.call(place) as float, 0.0)


func _follow() -> void:
	var camera: Camera3D = get_viewport().get_camera_3d()
	if camera == null or _port_id == 0:
		return
	var center: Vector2 = camera.unproject_position(_on_ground(_place) + Vector3.UP * MIDDLE)
	var free := Rect2(Vector2(0.0, top), size - Vector2(0.0, top)).grow(-MARGIN)
	var half: Vector2 = _wheel.get_combined_minimum_size() / 2.0
	_wheel.size = half * 2.0
	_wheel.position = (center.clamp(free.position + half, free.end - half) - half).round()
