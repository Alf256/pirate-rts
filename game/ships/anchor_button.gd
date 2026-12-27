class_name AnchorButton
extends Button
## Jette ou lève l'ancre des navires sélectionnés. Si l'un d'eux est à l'ancre, il la lève.
## La barre est étroite : le bouton n'a qu'une image, et n'est là que près d'une côte.

signal order_given(order: Order)

var map: SeaMap
var _ships: Array[Ship] = []


func _ready() -> void:
	pressed.connect(func() -> void:
		var ids: Array[int] = []
		for ship: Ship in _ships:
			ids.append(ship.id)
		order_given.emit(
			AnchorSystem.weigh_order(ids) if _is_any_down() else AnchorSystem.drop_order(ids)
		)
		set_pressed_no_signal(_is_any_down())
	)


func show_ships(ships: Array[Ship], balance: Balance) -> void:
	_ships = ships
	var highest: float = 0.0
	for ship: Ship in ships:
		highest = maxf(highest, ship.anchor)
	visible = highest > 0.0 or _is_any_down() or ships.any(func(ship: Ship) -> bool:
		return AnchorSystem.is_near_coast(map, balance, ship.position)
	)
	set_pressed_no_signal(_is_any_down())
	disabled = highest > 0.0 and not _is_any_down()
	text = "%d s" % ceili(highest * balance.anchor_weigh_time) if disabled else ""
	var title: String = "Jeter l'ancre"
	if disabled:
		title = "L'ancre remonte"
	elif _is_any_down():
		title = "Lever l'ancre"
	tooltip_text = title + (
		"\nÀ l'ancre, le pont est stable : %d points de chance de toucher de plus.\n"
		+ "Mais il faut %d secondes pour la lever avant de repartir."
	) % [roundi(balance.anchor_hit_chance * 100.0), roundi(balance.anchor_weigh_time)]


func _is_any_down() -> bool:
	return _ships.any(func(ship: Ship) -> bool: return ship.is_anchoring)
