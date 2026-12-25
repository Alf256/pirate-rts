class_name ShipPanel
extends MarginContainer
## Navires sélectionnés : le détail d'un seul, ou une fiche pour chacun.

signal order_given(order: Order)

const CARD_SCENE: PackedScene = preload("res://game/ships/ship_card.tscn")
const CARDS_PER_LINE: int = 5
## Écart compris.
const CARD_WIDTH: float = 123.0

var _balance := Balance.new()
var _view: PlayerView
var _selected: Array[int] = []

@onready var _details: HBoxContainer = %Details
@onready var _portrait: TextureRect = %Portrait
@onready var _name_editor: ShipNameEditor = %ShipNameEditor
@onready var _level: Label = %Level
@onready var _hull: ProgressBar = %Hull
@onready var _hull_text: Label = %HullText
@onready var _hold: GoodsCounts = %Hold
@onready var _hold_text: Label = %HoldText
@onready var _cards: HFlowContainer = %Cards


func _ready() -> void:
	_name_editor.order_given.connect(order_given.emit)


func set_selected(ship_ids: Array[int]) -> void:
	_selected = ship_ids
	_name_editor.set_selected(ship_ids)
	_refresh()


func show_view(view: PlayerView) -> void:
	_view = view
	_name_editor.show_view(view)
	_refresh()


func _refresh() -> void:
	var ships: Array[Ship] = []
	for ship_id: int in _selected:
		if _view != null and _view.ships.has(ship_id):
			ships.append(_view.ships[ship_id])
	visible = not ships.is_empty()
	_details.visible = ships.size() == 1
	_cards.visible = ships.size() > 1
	if _details.visible:
		_show_details(ships[0])
	elif _cards.visible:
		_show_cards(ships)


func _show_details(ship: Ship) -> void:
	_portrait.texture = Portraits.ship(ship.type, _view.players[ship.owner_id].faction)
	_level.text = _describe_level(ship)
	var max_hull: float = _balance.max_hull_of(ship.type)
	_hull.value = ship.hull / max_hull
	_hull_text.text = "Coque %d/%d" % [ceili(ship.hull), roundi(max_hull)]
	var aboard: Dictionary[int, String] = {}
	for goods: int in ship.hold:
		var count: int = ship.hold.count(goods)
		aboard[goods] = GoodsNames.NAMES[goods] + (" ×%d" % count if count > 1 else "")
	_hold.show_counts(aboard)
	var lines: PackedStringArray = []
	if not ship.has_cargo:
		lines.append("Cale vide")
	if ship.has_explorer:
		lines.append("Explorateur à bord")
	_hold_text.text = "  ·  ".join(lines)


func _show_cards(ships: Array[Ship]) -> void:
	_cards.custom_minimum_size.x = CARD_WIDTH * mini(ships.size(), CARDS_PER_LINE)
	while _cards.get_child_count() < ships.size():
		_cards.add_child(CARD_SCENE.instantiate())
	for index: int in _cards.get_child_count():
		var card: ShipCard = _cards.get_child(index)
		card.visible = index < ships.size()
		if card.visible:
			card.show_ship(ships[index], _balance)


func _describe_level(ship: Ship) -> String:
	if ship.level > _balance.ship_level_experience.size():
		return "%s  ·  Niveau %d (maximum)" % [ShipType.NAMES[ship.type], ship.level]
	return "%s  ·  Niveau %d  ·  expérience %d/%d" % [
		ShipType.NAMES[ship.type], ship.level, ship.experience, _balance.ship_level_experience[ship.level - 1]
	]
