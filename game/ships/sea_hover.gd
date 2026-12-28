class_name SeaHover
extends PointerHover
## Ce que l'on sait du navire ou de la baleine sous le pointeur. Rien n'est écrit au-dessus d'eux, et
## un navire ne montre sa barre de coque et sa couronne qu'à ce moment.

var _fleet: FleetDisplay
var _whales: WhaleDisplay
## Le navire sous le pointeur, ou 0.
var _ship_id: int = 0


func setup(fleet: FleetDisplay, whales: WhaleDisplay) -> void:
	_reach = OrderInput.PICK_RADIUS
	_fleet = fleet
	_whales = whales


func _process(delta: float) -> void:
	_ship_id = 0
	super(delta)
	_fleet.point_at(_ship_id)


## Son nom, sa classe et son niveau, puis ce qu'il a de particulier, une ligne chacun.
static func describe_ship(ship: Ship, view: PlayerView) -> String:
	var lines: PackedStringArray = []
	if not ship.ship_name.is_empty():
		lines.append(ship.ship_name)
	var parts: PackedStringArray = []
	if ShipClass.is_big(ship.ship_class) and not ship.is_trader:
		parts.append(ShipClass.NAMES[ship.ship_class])
	if ship.level > 1:
		parts.append("Niv. %d" % ship.level)
	if not parts.is_empty():
		lines.append("  ·  ".join(parts))
	var status: String = _status(ship)
	if not status.is_empty():
		lines.append(status)
	var soldiers: Soldiers = view.soldiers_aboard(ship.id)
	if soldiers != null:
		lines.append(
			"À bord : %s" % Soldiers.describe(soldiers.count, soldiers.faction, soldiers.weapon)
		)
	if ship.is_repairing:
		lines.append("En réparation")
	if lines.is_empty():
		lines.append(ShipClass.NAMES.get(ship.ship_class, "Navire") as String)
	return "\n".join(lines)


static func describe_whale(whale: Whale, balance: Balance) -> String:
	# De loin, on ne voit que son souffle.
	if whale.is_far:
		return ""
	var text: String = "%s  ·  Niv. %d" % [WhaleBreed.NAMES[whale.breed], whale.level]
	return text + "\nDangereuse" if balance.whale_ram_damage.has(whale.level) else text


## Qui le commande, ce qui le rend intouchable, ou son passé.
static func _status(ship: Ship) -> String:
	if ship.is_raft:
		var progress: int = floori(ship.rebuild_progress * 100.0)
		return "Radeau" if progress == 0 else "Radeau  ·  %d %%" % progress
	if Neutral.is_neutral(ship.owner_id):
		return Neutral.NAMES[ship.owner_id]
	if ship.is_trader:
		return (
			"Navire de commerce" if ship.is_company
			else "Contrebandier" if ship.is_smuggler
			else "Flotte des Indes" if ship.is_treasure else "Navire marchand"
		)
	if ship.is_rescue:
		return "Secours protégé" if ship.is_protected else "Secours"
	return ""


func _text_under_pointer() -> String:
	var texts: PackedStringArray = []
	var ids: Array[int] = []
	var places: Array[Vector3] = []
	for ship: Ship in _view.ships.values():
		var node: ShipNode = _fleet.node_for(ship.id)
		if node != null:
			texts.append(describe_ship(ship, _view))
			ids.append(ship.id)
			places.append(node.global_position)
	var balance: Balance = _view.balance()
	for whale: Whale in _view.whales.values():
		var node: WhaleNode = _whales.node_for(whale.id)
		if node != null and not whale.is_under:
			texts.append(describe_whale(whale, balance))
			places.append(node.global_position)
	var found: int = _closest(places)
	if found < 0:
		return ""
	# Les navires viennent avant les baleines.
	if found < ids.size():
		_ship_id = ids[found]
	return texts[found]
