class_name AnchorButton
extends Button
## Jette ou lève l'ancre des navires sélectionnés. Si l'un d'eux est à l'ancre, il la lève.

signal order_given(order: Order)

var _ships: Array[Ship] = []


func _ready() -> void:
	pressed.connect(func() -> void:
		var ids: Array[int] = []
		for ship: Ship in _ships:
			ids.append(ship.id)
		order_given.emit(
			AnchorSystem.weigh_order(ids) if _is_any_down() else AnchorSystem.drop_order(ids)
		)
	)


func show_ships(ships: Array[Ship], balance: Balance) -> void:
	_ships = ships
	var highest: float = 0.0
	for ship: Ship in ships:
		highest = maxf(highest, ship.anchor)
	disabled = highest > 0.0 and not _is_any_down()
	if disabled:
		text = "Lève l'ancre  %d s" % ceili(highest * balance.anchor_weigh_time)
	else:
		text = "Lever l'ancre" if _is_any_down() else "Jeter l'ancre"
	tooltip_text = (
		"À l'ancre, près d'une côte : le pont est stable, %d points de chance de toucher de plus.\n"
		+ "Mais il faut %d secondes pour la lever avant de repartir."
	) % [roundi(balance.anchor_hit_chance * 100.0), roundi(balance.anchor_weigh_time)]


func _is_any_down() -> bool:
	return _ships.any(func(ship: Ship) -> bool: return ship.is_anchoring)
