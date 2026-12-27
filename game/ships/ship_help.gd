class_name ShipHelp
extends Label
## Un « ? » qui dit au survol ce que fait le clic droit avec les navires sélectionnés.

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
	var unloaded: PackedStringArray = _unloaded(ships)
	if ships.all(func(id: int) -> bool: return _view.ships[id].is_raft):
		targets.append("votre port : s'y reconstruire")
	elif Faction.is_merchant(_view.players[_view.player_id].faction):
		if not unloaded.is_empty():
			targets.append("votre port : décharger %s" % " et ".join(unloaded))
		else:
			targets.append("votre port : charger")
		if BoardingSystem.has_letter_of_marque(_view.balance(), _view.player_id):
			targets.append("ennemi : aborder, ou couler avec Ctrl")
		elif ships.any(_sends_boats):
			targets.append("ennemi : aborder avec les baleinières, ou couler avec Ctrl")
		else:
			targets.append("ennemi : attaquer")
	else:
		targets.append("ennemi : aborder, ou couler avec Ctrl")
		if not unloaded.is_empty():
			targets.append("votre port : %s" % " et ".join(unloaded))
	if ships.any(func(id: int) -> bool: return _view.ships[id].ship_class == ShipClass.WHALER):
		targets.append("baleine : la traquer")
	if ships.any(func(id: int) -> bool: return _view.ships[id].has_explorer):
		targets.append("emplacement libre : fonder un port")
	if ships.any(func(id: int) -> bool: return _view.soldiers_aboard(id) != null):
		targets.append("terre : débarquer")
	tooltip_text = "Clic droit\n%s" % "\n".join(targets)


func _sends_boats(ship_id: int) -> bool:
	return BoardingSystem.sends_boats(_view.balance(), _view.ships[ship_id])


## Un autre navire marchand emmène son huile en Europe : il ne la rend pas au port.
func _unloaded(ships: Array[int]) -> PackedStringArray:
	var is_merchant: bool = Faction.is_merchant(_view.players[_view.player_id].faction)
	var aboard: Array[int] = []
	for id: int in ships:
		if not is_merchant or _view.ships[id].ship_class == ShipClass.WHALER:
			aboard.append_array(OilUnloadingSystem.catch_aboard(_view.ships[id]))
	var parts: PackedStringArray = []
	if Goods.WHALE_OIL in aboard:
		parts.append("l'huile" if is_merchant else "vendre l'huile")
	if Goods.FOOD in aboard:
		parts.append("la nourriture" if is_merchant else "décharger la nourriture")
	return parts
