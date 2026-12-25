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
	var targets: PackedStringArray = ["mer : y aller"]
	if ships.all(func(id: int) -> bool: return _view.ships[id].is_raft):
		targets.append("ton port : t'y reconstruire")
	elif Faction.is_merchant(_view.players[_view.player_id].faction):
		targets.append("ton port : charger")
		targets.append("ennemi : attaquer")
	else:
		targets.append("ennemi : aborder, ou couler avec Ctrl")
	if ships.any(func(id: int) -> bool: return _view.ships[id].has_explorer):
		targets.append("emplacement libre : fonder un port")
	if ships.any(func(id: int) -> bool: return _view.soldiers_aboard(id) != null):
		targets.append("terre : débarquer")
	text = "Clic droit  —  %s" % "  ·  ".join(targets)
