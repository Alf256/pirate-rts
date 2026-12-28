class_name FireControls
extends HBoxContainer
## Attitude de tir des navires sélectionnés, un ou plusieurs, et bouton qui commande leur
## bordée, puis leur ancre. S'ils n'ont pas tous la même, aucune n'est cochée.

signal order_given(order: Order)

## La barre est étroite : le nom entier se lit dans l'infobulle.
const CAPTIONS: Array[String] = ["À volonté", "Sur ordre", "Cessez"]
const HINTS: Array[String] = [
	"Les canons tirent seuls sur tout navire hostile ou neutre à portée.",
	"Les canons ne tirent que lorsque vous appuyez sur « Feu ! », ou sur F.",
	"Les canons ne tirent jamais, même si on vous attaque ou si vous avez désigné une cible.",
]

var _view: PlayerView
var _selected: Array[int] = []

@onready var _stances: Array[Node] = %Stances.get_children()
@onready var _fire: Button = %Fire
@onready var _anchor: AnchorButton = %Anchor


func _ready() -> void:
	_anchor.order_given.connect(order_given.emit)
	for stance: int in FireStance.ALL:
		var button: Button = _stances[stance]
		button.text = CAPTIONS[stance]
		button.tooltip_text = "%s\n%s" % [FireStance.NAMES[stance], HINTS[stance]]
		button.pressed.connect(func() -> void:
			order_given.emit(FireStanceSystem.set_order(_ids(_gunners()), stance))
			_refresh()
		)
	_fire.pressed.connect(func() -> void:
		order_given.emit(FireStanceSystem.fire_order(_ids(_waiting())))
	)


func setup(map: SeaMap) -> void:
	_anchor.map = map


func set_selected(ship_ids: Array[int]) -> void:
	_selected = ship_ids
	_refresh()


func show_view(view: PlayerView) -> void:
	_view = view
	_refresh()


func _refresh() -> void:
	var ships: Array[Ship] = _ships()
	visible = not ships.is_empty()
	if not visible:
		return
	var gunners: Array[Ship] = _gunners()
	(%Stances as Control).visible = not gunners.is_empty()
	for stance: int in FireStance.ALL:
		(_stances[stance] as Button).set_pressed_no_signal(gunners.all(
			func(ship: Ship) -> bool: return ship.fire_stance == stance
		))
	_anchor.show_ships(ships, _view.balance())
	var waiting: Array[Ship] = _waiting()
	_fire.visible = not waiting.is_empty()
	if not _fire.visible:
		return
	var left: float = INF
	for ship: Ship in waiting:
		left = minf(left, minf(ship.larboard_reload, ship.starboard_reload))
	_fire.disabled = left > BroadsideSystem.RELOAD_MARGIN
	_fire.text = "Recharge  %d s" % ceili(left) if _fire.disabled else "Feu ! (F)"


## Ceux que le joueur commande.
func _ships() -> Array[Ship]:
	var ships: Array[Ship] = []
	for ship_id: int in _selected:
		var ship: Ship = _view.ships.get(ship_id) if _view != null else null
		if (
			ship != null and ship.owner_id == _view.player_id
			and not ship.is_trader and not ship.is_raft and not ship.is_fishing_boat()
		):
			ships.append(ship)
	return ships


## Une pirogue n'aura jamais de canon à commander.
func _gunners() -> Array[Ship]:
	return _ships().filter(func(ship: Ship) -> bool: return not ship.is_pirogue())


func _waiting() -> Array[Ship]:
	return _gunners().filter(
		func(ship: Ship) -> bool: return ship.fire_stance == FireStance.ON_COMMAND
	)


static func _ids(ships: Array[Ship]) -> Array[int]:
	var ids: Array[int] = []
	for ship: Ship in ships:
		ids.append(ship.id)
	return ids
