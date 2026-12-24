class_name SettlersPanel
extends VBoxContainer
## Colons du port sélectionné : une ligne par unité, avec un bouton par ressource
## à portée. Le nom d'une unité la désigne pour défricher ou bâtir.

signal order_given(order: Order)
## Unité qui bâtira, ou 0 si toutes sont prises.
signal builder_changed(settlers_id: int)

const ROW_SCENE: PackedScene = preload("res://game/settlers/settlers_row.tscn")

var _view: PlayerView
var _port_id: int = 0
var _rows: Dictionary[int, SettlersRow] = {}
var _builder_id: int = 0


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
	visible = not units.is_empty()
	var ids: Array = units.map(func(unit: Settlers) -> int: return unit.id)
	for settlers_id: int in _rows.keys():
		if settlers_id not in ids:
			remove_child(_rows[settlers_id])
			_rows[settlers_id].queue_free()
			_rows.erase(settlers_id)
	_choose_builder(units)
	for unit: Settlers in units:
		if not _rows.has(unit.id):
			var row: SettlersRow = ROW_SCENE.instantiate()
			add_child(row)
			row.chosen.connect(_assign.bind(unit.id))
			row.picked.connect(_pick.bind(unit.id))
			_rows[unit.id] = row
		_rows[unit.id].show_settlers(unit, _view.ports[_port_id])
		_rows[unit.id].show_name(units.find(unit) + 1, unit, unit.id == _builder_id)


## Garde l'unité choisie tant qu'elle est libre, sinon prend la première libre.
func _choose_builder(units: Array[Settlers]) -> void:
	var free_ids: Array[int] = []
	for unit: Settlers in units:
		if not unit.is_busy():
			free_ids.append(unit.id)
	var builder_id: int = _builder_id
	if builder_id not in free_ids:
		builder_id = 0 if free_ids.is_empty() else free_ids[0]
	if builder_id != _builder_id:
		_builder_id = builder_id
		builder_changed.emit(builder_id)


func _pick(settlers_id: int) -> void:
	_builder_id = settlers_id
	builder_changed.emit(settlers_id)
	_refresh()


func _assign(goods: int, settlers_id: int) -> void:
	order_given.emit(HarvestSystem.assign_order(settlers_id, goods))
