class_name SoldiersPanel
extends HBoxContainer
## Unités de soldats choisies : leur image, leur effectif, leur arme et leur niveau, les
## boutons des armes et des renforts, et ce que fait le clic droit.

const TRENCH_HELP: String = "Creuser une tranchée (T : face au pointeur)
L'unité creuse sur place, face à l'ennemi le plus proche.
Dans un trou, les balles et les boulets la touchent bien moins."
const DIGGING: String = "Ils creusent. Donnez-leur un autre ordre pour arrêter."

signal order_given(order: Order)

var _view: PlayerView
var _soldiers_ids: Array[int] = []

@onready var _portrait: TextureRect = %SoldiersPortrait
@onready var _name: Label = %SoldiersName
@onready var _state: Label = %SoldiersState
@onready var _level: Label = %SoldiersLevel
@onready var _refill: ActionButton = %Refill
@onready var _trench: Button = %Trench
@onready var _weapons: WeaponChoice = %Weapons


func _ready() -> void:
	_refill.pressed.connect(_ask_refill)
	_trench.pressed.connect(_ask_trench)
	_weapons.order_given.connect(order_given.emit)


func show_view(view: PlayerView) -> void:
	_view = view
	_refresh()


func show_selected(soldiers_ids: Array[int]) -> void:
	_soldiers_ids = soldiers_ids
	_refresh()


func _chosen() -> Array[Soldiers]:
	var units: Array[Soldiers] = []
	for soldiers_id: int in _soldiers_ids:
		if _view != null and _view.soldiers.has(soldiers_id):
			units.append(_view.soldiers[soldiers_id])
	return units


func _refresh() -> void:
	var units: Array[Soldiers] = _chosen()
	visible = not units.is_empty()
	if units.is_empty():
		return
	_portrait.texture = Portraits.SPECIALISTS.get(units[0].weapon, Portraits.SOLDIERS[units[0].faction])
	var names: Array[String] = []
	for unit: Soldiers in units:
		var unit_name: String = Soldiers.name_of(unit.faction, unit.weapon)
		if unit_name not in names:
			names.append(unit_name)
	_name.text = ", ".join(names)
	if units.size() > 1:
		_name.text += "  ·  %d unités" % units.size()
	else:
		_name.text += "  ·  %s" % SoldiersWeapon.NAMES[units[0].weapon]
	if units.size() == 1 and Soldiers.SINGULARS.has(units[0].weapon):
		_name.text = (Soldiers.SINGULARS[units[0].weapon] as String).to_upper().left(1) + (Soldiers.SINGULARS[units[0].weapon] as String).substr(1)
	_level.visible = units.size() == 1
	_level.text = _describe_level(units[0])
	var count: int = 0
	var full: int = 0
	var doing: String = "à l'arrêt"
	for unit: Soldiers in units:
		count += unit.count
		full += _view.balance().unit_size_of(unit)
		if unit.is_digging():
			doing = "creusent une tranchée : %s" % Countdown.text(unit.dig_time)
		elif unit.is_fighting:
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
	var lack: String = _capture_lack(units)
	if not lack.is_empty():
		doing = lack
	if units.size() == 1 and units[0].weapon == SoldiersWeapon.MARMOSETS:
		doing = _describe_trainer(units[0], doing)
	# Un guerrier est seul : le compter ne dirait rien.
	_state.text = doing if full == 1 else "%d/%d soldats  ·  %s" % [count, full, doing]
	if units.all(func(unit: Soldiers) -> bool: return unit.cover > 0.5):
		_state.text += "  ·  à couvert"
	_weapons.show_units(units, _view)
	var is_digging: bool = units.all(func(unit: Soldiers) -> bool: return unit.is_digging())
	_trench.disabled = is_digging
	_trench.tooltip_text = DIGGING if is_digging else TRENCH_HELP
	var trainers: Array[Soldiers] = _trainers(units)
	_refill.show_action(
		marmoset_action(trainers, _view) if trainers.size() == units.size()
		else refill_action(units, _view)
	)


## Des guerriers trop peu nombreux autour d'un port ennemi, ou vide.
func _capture_lack(units: Array[Soldiers]) -> String:
	for port: Port in _view.ports.values():
		if port.owner_id == _view.player_id:
			continue
		var around: Array[Soldiers] = _view.soldiers.values().filter(func(unit: Soldiers) -> bool:
			return (
				unit.owner_id == _view.player_id and not unit.is_aboard()
				and SoldiersWeapon.can_fight(unit.weapon)
				and unit.position.distance_to(port.position) <= _view.balance().port_capture_range
			)
		)
		if units.any(func(unit: Soldiers) -> bool: return unit in around) and (
			not PortCaptureSystem.can_take(_view.balance(), around)
		):
			return "trop peu pour prendre le port : %d/%d" % [
				around.size(), _view.balance().warriors_to_capture
			]
	return ""


static func _trainers(units: Array[Soldiers]) -> Array[Soldiers]:
	return units.filter(
		func(unit: Soldiers) -> bool: return unit.weapon == SoldiersWeapon.MARMOSETS
	)


## « 1 ouistiti, 1 parti voler  ·  butin : 1 bois  ·  à l'arrêt »
func _describe_trainer(trainer: Soldiers, doing: String) -> String:
	var parts: PackedStringArray = [
		"%d ouistiti%s" % [trainer.marmosets, "s" if trainer.marmosets > 1 else ""]
	]
	var out: int = MarmosetSystem.away(_view.marmosets, trainer.id).size()
	if out > 0:
		parts[0] += ", %d parti%s voler" % [out, "s" if out > 1 else ""]
	if not trainer.loot.is_empty():
		var loot: Dictionary[int, int] = {}
		for goods: int in trainer.loot:
			loot[goods] = loot.get(goods, 0) + 1
		parts.append("butin : %s" % Cost.text(loot))
	parts.append(doing)
	return "  ·  ".join(parts)


## Remplacer un ouistiti perdu, pour le premier de ces dresseurs à qui il en manque.
static func marmoset_action(trainers: Array[Soldiers], view: PlayerView) -> BarAction:
	var lacking: Array[Soldiers] = _lacking(trainers, view)
	var action := BarAction.create(
		MarmosetSystem.REPLACE, "Ouistiti",
		Portraits.SPECIALISTS[SoldiersWeapon.MARMOSETS],
		"Un ouistiti libre de la troupe remplace un perdu, près d'un de vos villages.",
		MarmosetSystem.replace_order(0 if lacking.is_empty() else lacking[0].id)
	)
	if lacking.is_empty():
		action.note = "au complet"
		action.refusal = "Aucun ouistiti ne manque"
		return action
	action.note = ExploitationActions.free_text(view.free_marmosets())
	action.refusal = view.players[view.player_id].troop.lack(view.farm_carts, view.player_id, 1)
	if Barracks.port_near(view.balance(), lacking[0], view.own_ports()) == null:
		action.refusal = "Ramenez d'abord ce dresseur près d'un de vos villages"
	return action


static func _lacking(trainers: Array[Soldiers], view: PlayerView) -> Array[Soldiers]:
	return trainers.filter(func(unit: Soldiers) -> bool:
		return MarmosetSystem.missing(view.balance(), unit, view.marmosets) > 0
	)


func _describe_level(unit: Soldiers) -> String:
	var steps: Array[int] = _view.balance().soldiers_level_experience
	if unit.level > steps.size():
		return "Niveau %d (maximum)" % unit.level
	return "Niveau %d, expérience %d/%d" % [unit.level, unit.experience, steps[unit.level - 1]]


## Le bouton vaut pour toutes les unités incomplètes.
static func refill_action(units: Array[Soldiers], view: PlayerView) -> BarAction:
	var balance: Balance = view.balance()
	var port: Port = null if units.is_empty() else _refill_port(units[0], view)
	var delay: float = (
		balance.soldiers_refill_time if port == null else Barracks.refill_time(balance, port)
	)
	var action := BarAction.create(
		LandCombatSystem.REFILL, "Renforts",
		Portraits.SOLDIERS[view.players[view.player_id].faction],
		"L'unité rejoint votre lieu de recrutement le plus proche. Un soldat y arrive toutes les %s secondes." % (
			String.num(delay, 1).trim_suffix(".0").replace(".", ",")
		),
		LandCombatSystem.refill_order(0 if units.is_empty() else units[0].id)
	)
	var lacking: Array[Soldiers] = _incomplete(units, balance)
	if lacking.is_empty():
		action.note = "au complet"
		action.refusal = "Aucun soldat ne manque"
	elif to_refill(units, view).is_empty():
		action.note = "en cours"
		action.refusal = "Donnez-leur un autre ordre pour arrêter"
	else:
		var missing: int = 0
		for unit: Soldiers in lacking:
			missing += balance.unit_size_of(unit) - unit.count
		var price: Dictionary[int, int] = {}
		for goods: int in balance.soldiers_refill_cost:
			price[goods] = balance.soldiers_refill_cost[goods] * missing
		action.ask_price(price, view, port)
		if port == null:
			action.refusal = Barracks.advice(balance, view.player_id)
		elif Cost.missing(port, balance.soldiers_refill_cost).is_empty():
			# De quoi commencer suffit.
			action.refusal = ""
	return action


## Le port où cette unité se complète et qui paie, ou null : à portée, sinon le plus proche.
static func _refill_port(unit: Soldiers, view: PlayerView) -> Port:
	var balance: Balance = view.balance()
	var best: Port = Barracks.port_near(balance, unit, view.own_ports())
	if best != null:
		return best
	for port: Port in view.own_ports():
		if Barracks.is_in(balance, port) and (
			best == null
			or Barracks.place_of(balance, port).distance_to(unit.position)
			< Barracks.place_of(balance, best).distance_to(unit.position)
		):
			best = port
	return best


## Unités incomplètes qui n'attendent pas encore de renforts.
static func to_refill(units: Array[Soldiers], view: PlayerView) -> Array[Soldiers]:
	return _incomplete(units, view.balance()).filter(
		func(unit: Soldiers) -> bool: return not unit.is_refilling
	)


static func _incomplete(units: Array[Soldiers], balance: Balance) -> Array[Soldiers]:
	return units.filter(
		func(unit: Soldiers) -> bool: return unit.count < balance.unit_size_of(unit)
	)


func _ask_trench() -> void:
	for unit: Soldiers in _chosen():
		order_given.emit(TrenchSystem.dig_order(unit.id))


func _ask_refill() -> void:
	var lacking: Array[Soldiers] = _lacking(_trainers(_chosen()), _view)
	if not lacking.is_empty():
		order_given.emit(MarmosetSystem.replace_order(lacking[0].id))
	for unit: Soldiers in to_refill(_chosen(), _view):
		order_given.emit(LandCombatSystem.refill_order(unit.id))
