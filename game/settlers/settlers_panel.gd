class_name SettlersPanel
extends VBoxContainer
## Colons du port sélectionné : une ligne par unité. Son nom la choisit, pour
## abattre des arbres.

## Unité choisie, ou 0 si aucun port n'est sélectionné.
signal chosen_changed(settlers_id: int)

const ROW_SCENE: PackedScene = preload("res://game/settlers/settlers_row.tscn")

var _view: PlayerView
var _port_id: int = 0
var _rows: Dictionary[int, SettlersRow] = {}
var _chosen_id: int = 0
## Unités choisies avec elle, parfois dans d'autres ports.
var _group: Array[int] = []

@onready var _due: Label = %Due


func show_view(view: PlayerView) -> void:
	_view = view
	_refresh()


## 0 : aucun port sélectionné.
func show_selected(port_id: int) -> void:
	_port_id = port_id
	_refresh()


func row_for(settlers_id: int) -> SettlersRow:
	return _rows.get(settlers_id)


func _refresh() -> void:
	var units: Array[Settlers] = []
	if _view != null and _view.ports.has(_port_id):
		units = _view.settlers_of(_port_id)
	var due: PackedFloat32Array = []
	if _view != null and _view.ports.has(_port_id):
		due = _view.ports[_port_id].settlers_due
	_due.visible = not due.is_empty()
	_due.text = "\n".join(Array(due).map(
		func(left: float) -> String: return "Nouveaux colons dans %s" % Countdown.text(left)
	))
	visible = not (units.is_empty() and due.is_empty())
	var ids: Array = units.map(func(unit: Settlers) -> int: return unit.id)
	for settlers_id: int in _rows.keys():
		if settlers_id not in ids:
			remove_child(_rows[settlers_id])
			_rows[settlers_id].queue_free()
			_rows.erase(settlers_id)
	_choose(units)
	for unit: Settlers in units:
		if not _rows.has(unit.id):
			var row: SettlersRow = ROW_SCENE.instantiate()
			add_child(row)
			row.picked.connect(choose.bind(unit.id))
			_rows[unit.id] = row
		var port: Port = _view.ports[_port_id]
		_rows[unit.id].show_settlers(unit, port, _has_room_for(unit, units))
		_rows[unit.id].show_name(units.find(unit) + 1, unit.id == _chosen_id or unit.id in _group)


## Vrai si le stock garde une place pour la cargaison de cette unité, une fois rentrées
## celles que les autres sont parties chercher.
func _has_room_for(unit: Settlers, units: Array[Settlers]) -> bool:
	var port: Port = _view.ports[_port_id]
	var expected: int = port.stock_of(unit.goods)
	for other: Settlers in units:
		expected += int(other.trip_goods == unit.goods)
	return expected < port.stockpile_limit(_view.balance())


## Choisit cette unité du port sélectionné.
func choose(settlers_id: int) -> void:
	_chosen_id = settlers_id
	_group.clear()
	_refresh()
	chosen_changed.emit(_chosen_id)


func show_group(settlers_ids: Array[int]) -> void:
	_group = settlers_ids.duplicate()
	_refresh()


func _choose(units: Array[Settlers]) -> void:
	var ids: Array = units.map(func(unit: Settlers) -> int: return unit.id)
	if _chosen_id in ids:
		return
	var chosen_id: int = 0 if ids.is_empty() else ids[0]
	if chosen_id != _chosen_id:
		_chosen_id = chosen_id
		_group.clear()
		chosen_changed.emit(chosen_id)
