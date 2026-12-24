class_name ShipPanel
extends PanelContainer
## Niveau des navires sélectionnés et ce qui leur manque pour le suivant.

var _balance := Balance.new()
var _view: PlayerView
var _selected: Array[int] = []

@onready var _levels: Label = $Levels


func set_selected(ship_ids: Array[int]) -> void:
	_selected = ship_ids
	_refresh()


func show_view(view: PlayerView) -> void:
	_view = view
	_refresh()


func _refresh() -> void:
	var lines: PackedStringArray = []
	for ship_id: int in _selected:
		if _view != null and _view.ships.has(ship_id):
			lines.append(_describe(_view.ships[ship_id]))
	_levels.text = "\n".join(lines)
	visible = not lines.is_empty()


func _describe(ship: Ship) -> String:
	if ship.level > _balance.ship_level_experience.size():
		return "Navire niveau %d (maximum)" % ship.level
	return "Navire niveau %d  ·  expérience %d/%d" % [
		ship.level, ship.experience, _balance.ship_level_experience[ship.level - 1]
	]
