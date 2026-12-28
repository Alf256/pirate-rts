class_name SoldiersHover
extends PointerHover
## Ce que l'on sait de l'unité à terre sous le pointeur, à soi ou à un ennemi : combien ils
## sont, leur sorte et leur niveau.

var _soldiers: SoldiersDisplay


func setup(soldiers: SoldiersDisplay) -> void:
	_soldiers = soldiers


## « 6 mousquetaires  ·  Niv. 2 »
static func describe(unit: Soldiers, view: PlayerView) -> String:
	var text: String = Soldiers.describe(
		unit.count, unit.faction, unit.weapon
	)
	return text if unit.level == 1 else text + "  ·  Niv. %d" % unit.level


func _text_under_pointer() -> String:
	var units: Array[Soldiers] = []
	var places: Array[Vector3] = []
	for unit: Soldiers in _view.soldiers.values():
		var node: SoldiersNode = _soldiers.node_for(unit.id)
		if node != null:
			units.append(unit)
			places.append(node.global_position)
	var found: int = _closest(places)
	return "" if found < 0 else describe(units[found], _view)
