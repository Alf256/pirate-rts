class_name AttackInput
extends Node
## Actions des navires sélectionnés, au clavier. R : capacité du navire. H : lâcher les
## baleinières. F : la bordée de ceux qui attendent le commandement de leur joueur.

signal order_given(order: Order)

## Touches physiques : les mêmes lettres sur un clavier QWERTY ou AZERTY.
const ABILITY_KEY: Key = KEY_R
const WHALEBOATS_KEY: Key = KEY_H
const FIRE_KEY: Key = KEY_F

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
		var boats: Array[int] = ships.filter(
			func(id: int) -> bool: return _view.ships[id].is_fishing_boat()
		)
		if not boats.is_empty():
			order_given.emit(FishingSystem.cast_order(boats))
		if boats.size() < ships.size():
			order_given.emit(WhalingSystem.launch_order(ships))
	elif key.physical_keycode == FIRE_KEY and ships.any(func(id: int) -> bool:
		return _view.ships[id].fire_stance == FireStance.ON_COMMAND
	):
		order_given.emit(FireStanceSystem.fire_order(ships))
