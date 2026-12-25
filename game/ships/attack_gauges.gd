class_name AttackGauges
extends HBoxContainer
## Attente de chaque attaque des navires sélectionnés, et charge du tir long. Pour
## plusieurs navires, montre celui qui pourra tirer le premier.

const READY_COLOR: Color = Color(1.0, 0.9, 0.55)
const WAITING_COLOR: Color = Color(0.72, 0.68, 0.6)

var _view: PlayerView
var _selected: Array[int] = []
var _balance := Balance.new()

@onready var _larboard: VBoxContainer = $Larboard
@onready var _starboard: VBoxContainer = $Starboard
@onready var _long: VBoxContainer = $Long


func set_selected(ship_ids: Array[int]) -> void:
	_selected = ship_ids
	_refresh()


func show_view(view: PlayerView) -> void:
	_view = view
	_refresh()


func _refresh() -> void:
	var ships: Array[Ship] = []
	for ship_id: int in _selected:
		if _view != null and _view.ships.has(ship_id):
			ships.append(_view.ships[ship_id])
	visible = not ships.is_empty()
	if not visible:
		return
	var larboard: float = INF
	var starboard: float = INF
	var long: float = INF
	var charge: float = Ship.NOT_CHARGING
	for ship: Ship in ships:
		larboard = minf(larboard, ship.larboard_reload)
		starboard = minf(starboard, ship.starboard_reload)
		long = minf(long, ship.long_reload)
		charge = maxf(charge, ship.long_charge)
	_show_wait(_larboard, "Bâbord (E)", larboard, _balance.wide_shot_reload_time)
	_show_wait(_starboard, "Tribord (E)", starboard, _balance.wide_shot_reload_time)
	if charge >= 0.0:
		var ratio: float = charge / _balance.long_shot_charge_time
		_show(_long, "Charge %d %%" % roundi(ratio * 100.0), ratio, READY_COLOR)
	else:
		_show_wait(_long, "Tir long (F)", long, _balance.long_shot_reload_time)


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
