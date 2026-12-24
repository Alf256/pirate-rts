class_name ShipHelp
extends Label
## Rappelle ce que fait le clic droit avec les navires sélectionnés.

var _view: PlayerView
var _selected: Array[int] = []


func set_selected(ship_ids: Array[int]) -> void:
	_selected = ship_ids
	_refresh()


func show_view(view: PlayerView) -> void:
	_view = view
	_refresh()


func _refresh() -> void:
	var ships: Array[int] = _selected.filter(
		func(id: int) -> bool: return _view != null and _view.ships.has(id)
	)
	visible = not ships.is_empty()
	if not visible:
		return
	var lines: PackedStringArray = ["Clic droit :", "•  sur la mer, pour y aller"]
	if Faction.is_merchant(_view.players[_view.player_id].faction):
		lines.append("•  sur ton port, pour charger")
		lines.append("•  sur un ennemi, pour l'attaquer")
	else:
		lines.append("•  sur un ennemi, pour l'aborder")
		lines.append("•  avec Ctrl, pour le couler")
	if ships.any(func(id: int) -> bool: return _view.ships[id].has_explorer):
		lines.append("•  sur un emplacement libre, pour y fonder un port")
	text = "\n".join(lines)
