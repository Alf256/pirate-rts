class_name AmmoChoice
extends HBoxContainer
## Munitions des navires sélectionnés, en icônes : un bouton par sorte de boulet, pour choisir
## celle qu'ils tirent, encadrée, puis leur poudre. Ce qui manque est en rouge.

signal order_given(order: Order)

const FONT_SIZE: int = 11
const ICON_SIZE: int = 14
const CHOSEN: Color = Color(1.0, 0.9, 0.55)
const OTHER: Color = Color(0.82, 0.78, 0.7)
const EMPTY: Color = Color(1.0, 0.5, 0.4)

var _view: PlayerView
var _selected: Array[int] = []
var _buttons: Dictionary[int, Button] = {}
var _powder: Button
var _is_squeezed: bool = false


func _ready() -> void:
	add_theme_constant_override(&"separation", 3)
	for ammo: int in Ammo.ALL:
		var button: Button = _add_button(BuildingActions.FORGE_ICONS[ammo])
		button.pressed.connect(func() -> void:
			order_given.emit(MagazineSystem.choose_order(_ships_with_guns(), ammo))
		)
		_buttons[ammo] = button
	_powder = _add_button(GoodsIcon.TEXTURES[Goods.GUNPOWDER])
	_powder.disabled = true
	_refresh()


func _add_button(icon: Texture2D) -> Button:
	var button := Button.new()
	button.focus_mode = Control.FOCUS_NONE
	button.icon = icon
	button.add_theme_font_size_override(&"font_size", FONT_SIZE)
	button.add_theme_constant_override(&"icon_max_width", ICON_SIZE)
	button.add_theme_constant_override(&"h_separation", 2)
	button.add_theme_color_override(&"icon_disabled_color", Color.WHITE)
	add_child(button)
	_show_state(button, OTHER, false)
	return button


func _show_state(button: Button, color: Color, is_chosen: bool) -> void:
	var frame := StyleBoxFlat.new()
	frame.bg_color = Color(0.62, 0.4, 0.18) if is_chosen else Color.TRANSPARENT
	frame.border_color = CHOSEN
	frame.set_border_width_all(1 if is_chosen else 0)
	frame.set_corner_radius_all(4)
	frame.content_margin_left = 2.0
	frame.content_margin_right = 2.0
	for state: StringName in [&"normal", &"hover", &"pressed", &"disabled"]:
		button.add_theme_stylebox_override(state, frame)
	for state: StringName in [
		&"font_color", &"font_hover_color", &"font_pressed_color", &"font_disabled_color"
	]:
		button.add_theme_color_override(state, color)


func set_selected(ship_ids: Array[int]) -> void:
	_selected = ship_ids
	_refresh()


## Vrai : la place manque, il se cache.
func set_squeezed(is_squeezed: bool) -> void:
	if is_squeezed != _is_squeezed:
		_is_squeezed = is_squeezed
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
	visible = not ids.is_empty() and not _is_squeezed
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
		button.text = str(counts.get(ammo, 0))
		_show_state(
			button, CHOSEN if is_loaded else EMPTY if counts.is_empty() else OTHER, is_loaded
		)
		button.tooltip_text = "%s\n%s" % [describe(_view.balance(), ammo), (
			"Aucun à bord" if button.disabled
			else "Tirés maintenant" if is_loaded else "Cliquez pour les tirer"
		)]
	_powder.text = str(powder)
	_powder.tooltip_text = "Poudre pour %d tirs : chaque boulet en brûle un" % powder
	_show_state(_powder, OTHER if powder > 0 else EMPTY, false)


static func describe(balance: Balance, ammo: int) -> String:
	var damage: Array = balance.ammo_damage[ammo]
	if ammo == Ammo.ROUND_SHOT:
		return "Boulets pleins : dégâts normaux à toute distance"
	return "Boulets chaînés : dégâts %+d %% de près, %+d %% au bout de la portée" % [
		roundi((damage[0] - 1.0) * 100.0), roundi((damage[1] - 1.0) * 100.0)
	]
