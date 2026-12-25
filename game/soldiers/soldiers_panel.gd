class_name SoldiersPanel
extends HBoxContainer
## Unités de soldats choisies : leur image, leur effectif, leur arme et leur niveau, les
## boutons des armes et des renforts, et ce que fait le clic droit.

signal order_given(order: Order)

var _view: PlayerView
var _soldiers_ids: Array[int] = []

@onready var _portrait: TextureRect = %SoldiersPortrait
@onready var _name: Label = %SoldiersName
@onready var _state: Label = %SoldiersState
@onready var _help: Label = %SoldiersHelp
@onready var _refill: ActionButton = %Refill
@onready var _weapons: WeaponChoice = %Weapons


func _ready() -> void:
	_refill.pressed.connect(_ask_refill)
	_weapons.order_given.connect(order_given.emit)


func show_view(view: PlayerView) -> void:
	_view = view
	_refresh()


func show_selected(soldiers_ids: Array[int]) -> void:
	_soldiers_ids = soldiers_ids
	_refresh()


## À côté des navires, la place manque.
func show_help(is_shown: bool) -> void:
	_help.visible = is_shown


func _refresh() -> void:
	var units: Array[Soldiers] = []
	for soldiers_id: int in _soldiers_ids:
		if _view != null and _view.soldiers.has(soldiers_id):
			units.append(_view.soldiers[soldiers_id])
	visible = not units.is_empty()
	if units.is_empty():
		return
	var faction: int = _view.players[units[0].owner_id].faction
	_portrait.texture = Portraits.SOLDIERS[faction]
	_name.text = Soldiers.NAMES[faction]
	if units.size() > 1:
		_name.text += "  ·  %d unités" % units.size()
	else:
		_name.text += "  ·  %s  ·  %s" % [
			SoldiersWeapon.NAMES[units[0].weapon], _describe_level(units[0])
		]
	var count: int = 0
	var doing: String = "à l'arrêt"
	for unit: Soldiers in units:
		count += unit.count
		if unit.is_fighting:
			doing = "au combat"
		elif unit.target_id != 0:
			doing = "à l'attaque"
		elif unit.is_refilling:
			doing = "vont chercher des renforts" if unit.has_destination else "attendent des renforts"
		elif unit.boarding_ship_id != 0:
			doing = "vont embarquer"
		elif unit.has_destination and doing == "à l'arrêt":
			doing = "en marche"
	for port: Port in _view.ports.values():
		if port.capturer_id == _view.player_id and units.any(func(unit: Soldiers) -> bool:
			return unit.position.distance_to(port.position) <= _view.balance().port_capture_range
		):
			doing = "prennent le port : %s" % Countdown.text(port.capture_time_left)
	_state.text = "%d/%d soldats  ·  %s" % [
		count, _view.balance().soldiers_per_unit * units.size(), doing
	]
	_weapons.show_units(units, _view)
	_refill.show_action(_refill_action(units, faction))


func _describe_level(unit: Soldiers) -> String:
	var steps: Array[int] = _view.balance().soldiers_level_experience
	if unit.level > steps.size():
		return "Niveau %d (maximum)" % unit.level
	return "Niveau %d, expérience %d/%d" % [unit.level, unit.experience, steps[unit.level - 1]]


## Le bouton vaut pour toutes les unités incomplètes.
func _refill_action(units: Array[Soldiers], faction: int) -> BarAction:
	var balance: Balance = _view.balance()
	var action := BarAction.create(
		LandCombatSystem.REFILL, "Renforts", Portraits.SOLDIERS[faction],
		"L'unité rejoint ton port le plus proche. Un soldat y arrive toutes les %d secondes." % (
			roundi(balance.soldiers_refill_time)
		),
		LandCombatSystem.refill_order(units[0].id)
	)
	var lacking: Array[Soldiers] = _incomplete(units)
	if lacking.is_empty():
		action.note = "au complet"
		action.refusal = "Aucun soldat ne manque"
	elif lacking.all(func(unit: Soldiers) -> bool: return unit.is_refilling):
		action.note = "en cours"
		action.refusal = "Donne-leur un autre ordre pour arrêter"
	else:
		var missing: int = 0
		for unit: Soldiers in lacking:
			missing += balance.soldiers_per_unit - unit.count
		var price: Dictionary[int, int] = {}
		for goods: int in balance.soldiers_refill_cost:
			price[goods] = balance.soldiers_refill_cost[goods] * missing
		action.ask_price(price, _view)
		if Cost.missing(_view.own_ports(), balance.soldiers_refill_cost).is_empty():
			# De quoi commencer suffit.
			action.refusal = ""
	return action


func _incomplete(units: Array[Soldiers]) -> Array[Soldiers]:
	return units.filter(
		func(unit: Soldiers) -> bool: return unit.count < _view.balance().soldiers_per_unit
	)


func _ask_refill() -> void:
	for soldiers_id: int in _soldiers_ids:
		var unit: Soldiers = _view.soldiers.get(soldiers_id)
		if unit != null and not unit.is_refilling and not _incomplete([unit]).is_empty():
			order_given.emit(LandCombatSystem.refill_order(soldiers_id))
