class_name BarracksMenu
extends Control
## Menu en cercle autour d'une caserne du joueur, ouvert par un clic sur elle : recruter,
## puis armer et compléter les unités à sa portée. Au centre, son nom et sa fonction. Il
## suit la caserne quand la carte bouge, sans jamais sortir de l'écran.

signal selected(port_id: int)
signal order_given(order: Order)

const MARGIN: float = 8.0
const FADE_TIME: float = 0.15
## Distance où un clic désigne la caserne.
const PICK_RADIUS: float = 4.5
## Le cercle vise le milieu de la caserne.
const MIDDLE: float = 3.0
const NOBODY: String = "Aucune unité près de cette caserne"

## Hauteur de la barre du haut, que le menu ne couvre pas.
var top: float = 0.0

var _view: PlayerView
var _port_id: int = 0

@onready var _wheel: Control = %Wheel
@onready var _actions: ActionRing = %Actions
@onready var _title: Label = %BarracksTitle
@onready var _level: Label = %BarracksLevel
@onready var _effect: Label = %BarracksEffect
@onready var _units: Label = %BarracksUnits


func _ready() -> void:
	_actions.order_given.connect(_on_order_given)


## Port du joueur dont la caserne se trouve en ce point, ou 0.
static func port_at(view: PlayerView, point: Vector2) -> int:
	for port: Port in view.own_ports():
		if Barracks.is_in(port) and Barracks.place_of(port).distance_to(point) <= PICK_RADIUS:
			return port.id
	return 0


func show_view(view: PlayerView) -> void:
	_view = view
	if _port_id != 0 and not _has_barracks():
		# Prise ou détruite.
		select(0)
	_refresh()


## Port dont on ouvre la caserne, ou 0 pour fermer.
func select(port_id: int) -> void:
	if port_id == _port_id:
		return
	_port_id = port_id
	visible = port_id != 0
	_refresh()
	if visible:
		_place()
		modulate.a = 0.0
		create_tween().tween_property(self, ^"modulate:a", 1.0, FADE_TIME)
	selected.emit(port_id)


func port_id() -> int:
	return _port_id


func button_for(key: StringName) -> ActionButton:
	return _actions.button_for(key)


func _process(_delta: float) -> void:
	if visible:
		_place()


func _unhandled_input(event: InputEvent) -> void:
	if _port_id != 0 and event.is_action_pressed(&"ui_cancel"):
		select(0)
		get_viewport().set_input_as_handled()
		return
	# Le clic n'est pas retenu : le menu du port et la sélection se ferment d'eux-mêmes.
	var click := event as InputEventMouseButton
	if click == null or not click.pressed or click.button_index != MOUSE_BUTTON_LEFT:
		return
	if _view == null or click.shift_pressed:
		return
	var point: Variant = MapSpace.under_pointer(get_viewport().get_camera_3d(), click.position)
	select(port_at(_view, point as Vector2) if point != null else 0)


func _has_barracks() -> bool:
	return (
		_view.ports[_port_id].owner_id == _view.player_id and Barracks.is_in(_view.ports[_port_id])
	)


func _refresh() -> void:
	if _port_id == 0 or _view == null:
		return
	var port: Port = _view.ports[_port_id]
	var index: int = Barracks.index_in(port)
	var near: Array[Soldiers] = _units_near()
	_title.text = Building.NAMES[port.buildings[index]]
	_level.text = "Niveau %d" % port.building_levels[index]
	_effect.text = describe(_view.balance(), port.buildings[index], port.building_levels[index])
	_units.text = "%d unité%s à portée" % [near.size(), "s" if near.size() > 1 else ""]
	var actions: Array[BarAction] = [_recruit_action(port), _special_action(port)]
	for weapon: int in SoldiersWeapon.of_faction(_view.players[_view.player_id].faction):
		actions.append(_weapon_action(weapon, near))
	actions.append(_refill_action(near))
	_actions.show_actions(actions)


## Fonction d'une caserne à ce niveau.
static func describe(balance: Balance, building: int, level: int) -> String:
	match building:
		Building.MUSKETEERS_HALL:
			return "Une recrue commence avec %d points d'expérience" % (
				balance.musketeers_hall_experience[level - 1]
			)
		Building.PRESIDIO:
			return "Les renforts arrivent %s fois plus vite" % String.num(
				balance.presidio_refill_speed[level - 1], 1
			).trim_suffix(".0").replace(".", ",")
	var most: int = balance.tavern_free_recruits[level - 1]
	return "Un abordage offre une recrue%s. Un navire réparé ici aborde %d %% plus vite" % [
		"" if most == 1 else ", %d d'avance au plus" % most,
		roundi(balance.tavern_boarding_speed[level - 1] * 100.0),
	]


## Unités du joueur que cette caserne peut armer et compléter.
func _units_near() -> Array[Soldiers]:
	var own: Array[Port] = [_view.ports[_port_id]]
	return _view.soldiers.values().filter(func(unit: Soldiers) -> bool:
		return (
			unit.owner_id == _view.player_id and not unit.is_aboard()
			and Barracks.port_near(_view.balance(), unit, own) != null
		)
	)


func _recruit_action(port: Port) -> BarAction:
	var balance: Balance = _view.balance()
	var player: Player = _view.players[_view.player_id]
	var action := BarAction.create(
		SoldiersSystem.RECRUIT, Soldiers.NAMES[player.faction], Portraits.SOLDIERS[player.faction],
		"%d soldats, qui marchent et prennent la mer sur vos navires" % balance.soldiers_per_unit,
		SoldiersSystem.recruit_order(port.id)
	)
	var count: int = SoldiersSystem.count_of(_view.soldiers, _view.player_id)
	var most: int = balance.max_soldiers_of(_view.player_id)
	if port.is_recruiting():
		_await_porters(action)
	elif count >= most:
		action.note = "%d/%d" % [count, most]
		action.refusal = SoldiersSystem.full_text(balance, _view.player_id)
	elif Barracks.is_recruit_free(player, port):
		action.note = "gratuit" if player.free_recruits == 1 else "%d gratuits" % player.free_recruits
	else:
		action.ask_price(balance.soldiers_cost, _view)
	return action


func _special_action(port: Port) -> BarAction:
	var balance: Balance = _view.balance()
	var weapon: int = SoldiersWeapon.special_of(_view.players[_view.player_id].faction)
	var action := BarAction.create(
		SoldiersSystem.RECRUIT_SPECIAL, Soldiers.SPECIAL_NAMES[weapon], Portraits.SPECIALISTS[weapon],
		"%d hommes. %s.\n%s" % [
			balance.special_unit_sizes[weapon], WeaponChoice.USES[weapon],
			WeaponChoice.describe(balance, weapon),
		],
		SoldiersSystem.recruit_special_order(port.id)
	)
	var count: int = SoldiersSystem.count_of(_view.soldiers, _view.player_id)
	var most: int = balance.max_soldiers_of(_view.player_id)
	if not Barracks.trains_special(balance, port):
		var level: int = balance.special_unit_level_of(_view.player_id)
		action.note = "niveau %d" % level
		action.refusal = "Améliorez cette caserne au niveau %d" % level
	elif port.is_recruiting():
		_await_porters(action)
	elif count >= most:
		action.note = "%d/%d" % [count, most]
		action.refusal = SoldiersSystem.full_text(balance, _view.player_id)
	else:
		action.ask_price(balance.special_unit_costs[weapon], _view)
	return action


func _await_porters(action: BarAction) -> void:
	action.note = "en route"
	action.refusal = SoldiersSystem.RECRUITING


func _weapon_action(weapon: int, near: Array[Soldiers]) -> BarAction:
	var taking: Array[Soldiers] = WeaponChoice.without(weapon, near)
	var action: BarAction = WeaponChoice.action_for(weapon, taking, _view)
	if near.is_empty():
		action.refusal = NOBODY
	elif near.all(func(unit: Soldiers) -> bool: return SoldiersWeapon.is_special(unit.weapon)):
		action.note = ""
		action.refusal = "Une unité spéciale garde son arme"
	elif taking.is_empty():
		action.note = "équipé"
		action.refusal = "Vos unités à portée la portent déjà"
	return action


func _refill_action(near: Array[Soldiers]) -> BarAction:
	var action: BarAction = SoldiersPanel.refill_action(near, _view)
	if near.is_empty():
		action.note = ""
		action.refusal = NOBODY
	return action


## Une arme et des renforts valent pour toutes les unités à portée.
func _on_order_given(order: Order) -> void:
	if order.type in [SoldiersSystem.RECRUIT, SoldiersSystem.RECRUIT_SPECIAL]:
		order_given.emit(order)
	elif order.type == LandCombatSystem.REFILL:
		for unit: Soldiers in SoldiersPanel.to_refill(_units_near(), _view):
			order_given.emit(LandCombatSystem.refill_order(unit.id))
	else:
		var weapon: int = WeaponSystem.ORDERS.find_key(order.type)
		for unit: Soldiers in WeaponChoice.without(weapon, _units_near()):
			order_given.emit(WeaponSystem.equip_order(unit.id, weapon))


func _place() -> void:
	var camera: Camera3D = get_viewport().get_camera_3d()
	if camera == null or _view == null or _port_id == 0:
		return
	var barracks: Vector2 = camera.unproject_position(
		MapSpace.to_scene(Barracks.place_of(_view.ports[_port_id])) + Vector3.UP * MIDDLE
	)
	var free := Rect2(Vector2(0.0, top), size - Vector2(0.0, top)).grow(-MARGIN)
	var half: Vector2 = _wheel.get_combined_minimum_size() / 2.0
	_wheel.size = half * 2.0
	_wheel.position = (barracks.clamp(free.position + half, free.end - half) - half).round()
