class_name AttackInput
extends Node
## Actions des navires sélectionnés, au clavier. R : capacité du navire. H : lâcher les
## baleinières. Les canons, eux, tirent seuls.

signal order_given(order: Order)

## Touches physiques : les mêmes lettres sur un clavier QWERTY ou AZERTY.
const ABILITY_KEY: Key = KEY_R
const WHALEBOATS_KEY: Key = KEY_H

var _view: PlayerView
var _selected: Array[int] = []


func set_selected(ship_ids: Array[int]) -> void:
	_selected = ship_ids


func show_view(view: PlayerView) -> void:
	_view = view


func _unhandled_key_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo or _view == null:
		return
	# Ctrl et compagnie : un raccourci, pas une action.
	if key.ctrl_pressed or key.alt_pressed or key.meta_pressed:
		return
	var ships: Array[int] = _selected.filter(func(id: int) -> bool:
		return _view.ships.has(id) and _view.ships[id].owner_id == _view.player_id
	)
	if ships.is_empty():
		return
	if key.physical_keycode == ABILITY_KEY:
		order_given.emit(AbilitySystem.use_order(ships))
	elif key.physical_keycode == WHALEBOATS_KEY:
		order_given.emit(WhalingSystem.launch_order(ships))
