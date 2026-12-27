class_name AttackGauges
extends HBoxContainer
## Capacité des navires sélectionnés. Pour plusieurs, montre celui qui l'aura le premier.

const READY_COLOR: Color = Color(1.0, 0.9, 0.55)
const WAITING_COLOR: Color = Color(0.72, 0.68, 0.6)

var _view: PlayerView
var _selected: Array[int] = []
var _balance := Balance.new()

@onready var _ability: VBoxContainer = $Ability


func set_selected(ship_ids: Array[int]) -> void:
	_selected = ship_ids
	_refresh()


func show_view(view: PlayerView) -> void:
	_view = view
	_balance = view.balance()
	_refresh()


func _refresh() -> void:
	var ships: Array[Ship] = []
	for ship_id: int in _selected:
		if _view != null and _view.ships.has(ship_id) and not _view.ships[ship_id].is_raft:
			ships.append(_view.ships[ship_id])
	visible = not ships.is_empty()
	if not visible:
		return
	var ability: Ship = ships[0]
	for ship: Ship in ships:
		if ship.ability_reload < ability.ability_reload:
			ability = ship
	_show_ability(ability)


func _show_ability(ship: Ship) -> void:
	var stats: ShipStats = _balance.ship_stats[ship.type]
	_ability.tooltip_text = "%s : %s" % [
		ShipType.ABILITIES[ship.type], describe_ability(ship.type, stats)
	]
	if ship.is_ability_active():
		_show(
			_ability, "%s  %d s" % [ShipType.ABILITIES[ship.type], ceili(ship.ability_left)],
			ship.ability_left / stats.ability_time, READY_COLOR
		)
	else:
		_show_wait(
			_ability, "%s (R)" % ShipType.ABILITIES[ship.type], ship.ability_reload,
			_balance.ability_reload_time_of(ship)
		)


static func describe_ability(type: int, stats: ShipStats) -> String:
	var seconds: String = "pendant %d secondes" % roundi(stats.ability_time)
	match type:
		ShipType.GALLEON:
			return "%s, il ne reçoit que %d %% des dégâts" % [
				seconds, roundi(stats.ability_effect * 100.0)
			]
		ShipType.BRIG:
			return "%s, il va %d %% plus vite" % [
				seconds, roundi((stats.ability_effect - 1.0) * 100.0)
			]
	return "%s, elle vire %d fois plus vite" % [seconds, roundi(stats.ability_effect)]


func _show_wait(gauge: VBoxContainer, title: String, left: float, total: float) -> void:
	if left <= 0.0:
		_show(gauge, title, 1.0, READY_COLOR)
	else:
		_show(gauge, "%s  %d s" % [title, ceili(left)], 1.0 - left / total, WAITING_COLOR)


func _show(gauge: VBoxContainer, text: String, ratio: float, color: Color) -> void:
	var label: Label = gauge.get_node("Label")
	label.text = text
	label.modulate = color
	var bar: ProgressBar = gauge.get_node("Bar")
	bar.value = ratio
	bar.modulate = color
