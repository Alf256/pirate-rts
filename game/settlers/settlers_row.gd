class_name SettlersRow
extends HBoxContainer
## Une unité de colons et ce qu'elle fait.

signal picked

const HINT: String = "Cliquez pour choisir ces colons."

@onready var _name: Button = $Name
@onready var _status: Label = $Status


func _ready() -> void:
	_name.pressed.connect(picked.emit)


## `place` est son rang dans le port.
func show_name(place: int, is_chosen: bool) -> void:
	_name.text = "Colons %d" % place
	_name.tooltip_text = HINT
	_name.set_pressed_no_signal(is_chosen)


## `has_room` : le stock a une place pour le bois qu'elle doit rapporter.
func show_settlers(settlers: Settlers, port: Port, has_room: bool = false) -> void:
	_status.text = _describe(settlers, port, has_room)
	_status.tooltip_text = _status.text


## Bâtiment en chantier, ou niveau visé par une amélioration.
func _work_name(settlers: Settlers, port: Port) -> String:
	if settlers.is_opening:
		return Deposit.EXPLOITATIONS[settlers.opening_goods]
	if settlers.building != Building.NONE:
		return Building.NAMES[settlers.building]
	if settlers.is_upgrading and settlers.opening_goods != Goods.NONE:
		return "%s niv. %d" % [
			Deposit.EXPLOITATIONS[settlers.opening_goods],
			port.opened_level(settlers.opening_goods) + 1,
		]
	if settlers.is_lighting:
		return "Feu de port"
	var index: int = port.building_at(settlers.building_place)
	if settlers.is_repairing:
		return "Réparation" if index < 0 else "%s à réparer" % Building.NAMES[port.buildings[index]]
	if index < 0:
		return "Port niv. %d" % (port.level + 1)
	return "%s niv. %d" % [Building.NAMES[port.buildings[index]], port.building_levels[index] + 1]


func _describe(settlers: Settlers, port: Port, has_room: bool) -> String:
	if settlers.is_fleeing():
		if settlers.position != port.position:
			return "Attaqués : ils courent au port"
		return "À l'abri : %s" % Countdown.text(settlers.shelter_time)
	if settlers.is_building() and not settlers.is_travelling():
		return "%s dans %s" % [
			_work_name(settlers, port), Countdown.text(settlers.building_time_left)
		]
	if settlers.goods == Goods.NONE:
		return "Aucun arbre à portée"
	if not settlers.is_travelling():
		return "Bois : les arbres repoussent" if has_room else "Bois : stock plein"
	var text: String = "Bois dans %s" % Countdown.text(settlers.time_left)
	if settlers.is_building():
		text += ", puis %s" % _work_name(settlers, port).to_lower()
	return text
