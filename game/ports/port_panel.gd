class_name PortPanel
extends VBoxContainer
## Port sélectionné par un clic gauche : son niveau, ses terrains libres et son stock.

signal selected(port_id: int)

const PICK_RADIUS: float = 10.0
const ADJECTIVES: Dictionary[int, String] = {
	Faction.ENGLISH: "anglais",
	Faction.FRENCH: "français",
	Faction.SPANISH: "espagnol",
	Faction.PIRATE: "pirate",
}

var _balance := Balance.new()
var _view: PlayerView
var _port_id: int = 0

@onready var _portrait: TextureRect = %Portrait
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
	if _view == null:
		return
	var point: Variant = MapSpace.under_pointer(get_viewport().get_camera_3d(), click.position)
	select(_own_port_at(point as Vector2) if point != null else 0)


func _own_port_at(point: Vector2) -> int:
	for port: Port in _view.own_ports():
		if port.position.distance_to(point) <= PICK_RADIUS:
			return port.id
	return 0


func _refresh() -> void:
	var port: Port = _view.ports.get(_port_id) if _view != null else null
	visible = port != null
	if port == null:
		return
	var faction: int = _view.players[port.owner_id].faction
	_portrait.texture = Portraits.PORTS[faction]
	_title.text = "Port %s" % ADJECTIVES[faction]
	_level.text = "%s\nTerrains libres : %d" % [
		_describe_level(port), port.free_plots(_view.settlers_of(port.id))
	]
	var counts: Dictionary[int, String] = {}
	for goods: int in port.offered_goods():
		counts[goods] = "%d/%d" % [port.stock_of(goods), port.stockpile_limit(_balance)]
	_stock.show_counts(counts)


func _describe_level(port: Port) -> String:
	if port.level > _balance.port_level_experience.size():
		return "Niveau %d (maximum)" % port.level
	return "Niveau %d  ·  %d/%d" % [
		port.level, port.experience, _balance.port_level_experience[port.level - 1]
	]
