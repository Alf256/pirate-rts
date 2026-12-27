class_name PortPanel
extends VBoxContainer
## Port sélectionné par un clic gauche : son nom, son niveau et son stock.

signal selected(port_id: int)

const PICK_RADIUS: float = 10.0
const ADJECTIVES: Dictionary[int, String] = {
	Faction.ENGLISH: "anglais",
	Faction.FRENCH: "français",
	Faction.SPANISH: "espagnol",
	Faction.PIRATE: "pirate",
}

## Dit si le pointeur désigne un ouvrage qui a son propre menu.
var is_elsewhere: Callable = func(_pointer: Vector2) -> bool: return false

var _balance := Balance.new()
var _view: PlayerView
var _port_id: int = 0

@onready var _title: Label = %PortTitle
@onready var _level: Label = %Level
@onready var _stock: GoodsCounts = %Stock


func show_view(view: PlayerView) -> void:
	_view = view
	_balance = view.balance()
	_refresh()


## 0 : aucun port.
func select(port_id: int) -> void:
	_port_id = port_id
	selected.emit(port_id)
	_refresh()


## Le clic n'est pas retenu : Selection vide la sélection de navires.
func _unhandled_input(event: InputEvent) -> void:
	var click := event as InputEventMouseButton
	if click == null or not click.pressed or click.button_index != MOUSE_BUTTON_LEFT:
		return
	# Maj ajoute une unité à celles déjà choisies : le port ne change pas.
	if _view == null or click.shift_pressed:
		return
	if is_elsewhere.call(click.position):
		select(0)
		return
	var point: Variant = MapSpace.under_pointer(get_viewport().get_camera_3d(), click.position)
	select(_own_port_at(point as Vector2) if point != null else 0)


func _own_port_at(point: Vector2) -> int:
	if BarracksMenu.port_at(_view, point) != 0:
		# Une taverne a son propre menu.
		return 0
	for port: Port in _view.own_ports():
		if port.position.distance_to(point) <= PICK_RADIUS or is_on_fort(port, point):
			return port.id
	return 0


## Vrai si ce point est dans les murs du Fort de ce port.
static func is_on_fort(port: Port, point: Vector2) -> bool:
	var fort: int = port.buildings.find(Building.FORT)
	return fort >= 0 and port.building_places[fort].distance_to(point) <= Balance.FORT_RADIUS


func _refresh() -> void:
	var port: Port = _view.ports.get(_port_id) if _view != null else null
	visible = port != null
	if port == null:
		return
	_title.text = "Port %s" % ADJECTIVES[_view.players[port.owner_id].faction]
	_level.text = _describe_level(port)
	var counts: Dictionary[int, String] = {}
	for goods: int in port.offered_goods():
		counts[goods] = "%d/%d" % [port.stock_of(goods), port.stockpile_limit(_balance)]
	_stock.show_counts(counts)


func _describe_level(port: Port) -> String:
	if port.level >= Balance.MAX_LEVEL:
		return "Niveau %d (maximum)" % port.level
	return "Niveau %d sur %d" % [port.level, Balance.MAX_LEVEL]
