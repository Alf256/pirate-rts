class_name SoldiersPanel
extends HBoxContainer
## Unités de soldats choisies : leur image, leur effectif et ce que fait le clic droit.

var _view: PlayerView
var _soldiers_ids: Array[int] = []

@onready var _portrait: TextureRect = %SoldiersPortrait
@onready var _name: Label = %SoldiersName
@onready var _state: Label = %SoldiersState
@onready var _help: Label = %SoldiersHelp


func show_view(view: PlayerView) -> void:
	_view = view
	_refresh()


func show_selected(soldiers_ids: Array[int]) -> void:
	_soldiers_ids = soldiers_ids
	_refresh()


## À côté des navires, la place manque.
func show_help(is_shown: bool) -> void:
	_help.visible = is_shown


func _refresh() -> void:
	var units: Array[Soldiers] = []
	for soldiers_id: int in _soldiers_ids:
		if _view != null and _view.soldiers.has(soldiers_id):
			units.append(_view.soldiers[soldiers_id])
	visible = not units.is_empty()
	if units.is_empty():
		return
	var faction: int = _view.players[units[0].owner_id].faction
	_portrait.texture = Portraits.SOLDIERS[faction]
	_name.text = Soldiers.NAMES[faction]
	if units.size() > 1:
		_name.text += "  ·  %d unités" % units.size()
	var count: int = 0
	var doing: String = "à l'arrêt"
	for unit: Soldiers in units:
		count += unit.count
		if unit.boarding_ship_id != 0:
			doing = "vont embarquer"
		elif unit.has_destination and doing == "à l'arrêt":
			doing = "en marche"
	_state.text = "%d/%d soldats  ·  %s" % [
		count, _view.balance().soldiers_per_unit * units.size(), doing
	]
