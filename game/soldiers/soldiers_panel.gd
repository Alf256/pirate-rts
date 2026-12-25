class_name SoldiersPanel
extends HBoxContainer
## Unité de soldats choisie : son image, son effectif et ce que fait le clic droit.

var _view: PlayerView
var _soldiers_id: int = 0

@onready var _portrait: TextureRect = %SoldiersPortrait
@onready var _name: Label = %SoldiersName
@onready var _state: Label = %SoldiersState


func show_view(view: PlayerView) -> void:
	_view = view
	_refresh()


## 0 : aucune unité.
func show_selected(soldiers_id: int) -> void:
	_soldiers_id = soldiers_id
	_refresh()


func _refresh() -> void:
	var unit: Soldiers = _view.soldiers.get(_soldiers_id) if _view != null else null
	visible = unit != null
	if unit == null:
		return
	var faction: int = _view.players[unit.owner_id].faction
	_portrait.texture = Portraits.SOLDIERS[faction]
	_name.text = Soldiers.NAMES[faction]
	var doing: String = "à l'arrêt"
	if unit.boarding_ship_id != 0:
		doing = "vont embarquer"
	elif unit.has_destination:
		doing = "en marche"
	_state.text = "%d/%d soldats  ·  %s" % [unit.count, _view.balance().soldiers_per_unit, doing]
