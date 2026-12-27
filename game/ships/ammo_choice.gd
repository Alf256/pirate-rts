class_name AmmoChoice
extends HBoxContainer
## Munitions des navires sélectionnés : un bouton par sorte de boulet, pour choisir celle qu'ils
## tirent, puis leur poudre. Ce qui manque est en rouge.

signal order_given(order: Order)

const FONT_SIZE: int = 11
const CHOSEN: Color = Color(1.0, 0.9, 0.55)
const OTHER: Color = Color(0.82, 0.78, 0.7)
const EMPTY: Color = Color(1.0, 0.5, 0.4)

var _view: PlayerView
var _selected: Array[int] = []
var _buttons: Dictionary[int, Button] = {}
var _powder := Label.new()


func _ready() -> void:
	add_theme_constant_override(&"separation", 8)
	for ammo: int in Ammo.ALL:
		var button := Button.new()
		button.focus_mode = Control.FOCUS_NONE
		button.flat = true
		button.add_theme_font_size_override(&"font_size", FONT_SIZE)
		for state: StringName in [&"normal", &"hover", &"pressed", &"disabled"]:
			button.add_theme_stylebox_override(state, StyleBoxEmpty.new())
		add_child(button)
		button.pressed.connect(func() -> void:
			order_given.emit(MagazineSystem.choose_order(_ships_with_guns(), ammo))
		)
		_buttons[ammo] = button
	_powder.add_theme_font_size_override(&"font_size", FONT_SIZE)
	_powder.mouse_filter = Control.MOUSE_FILTER_STOP
	_powder.tooltip_text = "Chaque boulet tiré brûle une charge de poudre"
	add_child(_powder)
	_refresh()


func set_selected(ship_ids: Array[int]) -> void:
	_selected = ship_ids
	_refresh()


func show_view(view: PlayerView) -> void:
	_view = view
	_refresh()


func _ships_with_guns() -> Array[int]:
	return _selected.filter(func(id: int) -> bool:
		return (
			_view != null and _view.ships.has(id) and not _view.ships[id].is_raft
			and _view.ships[id].gun_count() > 0
		)
	)


func _refresh() -> void:
	var ids: Array[int] = _ships_with_guns()
	visible = not ids.is_empty()
	if not visible:
		return
	var counts: Dictionary[int, int] = {}
	var loaded: Dictionary[int, bool] = {}
	var powder: int = 0
	for id: int in ids:
		var ship: Ship = _view.ships[id]
		powder += ship.powder
		loaded[ship.loaded_ammo()] = true
		for ammo: int in ship.shots:
			counts[ammo] = counts.get(ammo, 0) + ship.shots[ammo]
	for ammo: int in _buttons:
		var button: Button = _buttons[ammo]
		var is_loaded: bool = loaded.has(ammo)
		button.disabled = not counts.has(ammo)
		button.text = "%s%s %d" % ["● " if is_loaded else "", Ammo.SHORT_NAMES[ammo], counts.get(ammo, 0)]
		button.modulate = CHOSEN if is_loaded else (EMPTY if counts.is_empty() else OTHER)
		button.tooltip_text = "%s\n%s" % [describe(_view.balance(), ammo), (
			"Aucun à bord" if button.disabled
			else "Tirés maintenant" if is_loaded else "Cliquez pour les tirer"
		)]
	_powder.text = "Poudre %d" % powder
	_powder.modulate = OTHER if powder > 0 else EMPTY


static func describe(balance: Balance, ammo: int) -> String:
	var damage: Array = balance.ammo_damage[ammo]
	if ammo == Ammo.ROUND_SHOT:
		return "Boulets pleins : dégâts normaux à toute distance"
	return "Boulets chaînés : dégâts %+d %% de près, %+d %% au bout de la portée" % [
		roundi((damage[0] - 1.0) * 100.0), roundi((damage[1] - 1.0) * 100.0)
	]
