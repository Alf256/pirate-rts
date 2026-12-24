class_name PortActions
extends VBoxContainer
## Ce que peut faire le port sélectionné : construire un navire, et confier à
## l'unité de colons choisie un terrain à défricher ou un bâtiment.

signal order_given(order: Order)

const SHIP: StringName = ConstructionSystem.BUILD
const CANCEL: StringName = ConstructionSystem.CANCEL
const NO_SETTLERS: String = "Tous les colons de ce port travaillent déjà"
const SHIP_ICON: Texture2D = preload("res://assets/hud/ship.png")

var _balance := Balance.new()
var _view: PlayerView
var _port_id: int = 0
var _builder_id: int = 0

@onready var _actions: ActionGrid = %Actions
@onready var _status: Label = %Status
@onready var _progress: ProgressBar = %Progress


func _ready() -> void:
	_actions.order_given.connect(order_given.emit)


func show_view(view: PlayerView) -> void:
	_view = view
	_balance = view.balance()
	_refresh()


## 0 : aucun port sélectionné.
func show_selected(port_id: int) -> void:
	_port_id = port_id
	_refresh()


## Unité de colons qui travaillera, ou 0 si toutes sont prises.
func set_builder(settlers_id: int) -> void:
	_builder_id = settlers_id
	_refresh()


func button_for(key: StringName) -> ActionButton:
	return _actions.button_for(key)


func _refresh() -> void:
	var port: Port = _view.ports.get(_port_id) if _view != null else null
	visible = port != null
	if port == null:
		return
	var actions: Array[BarAction] = [
		_cancel_action(port) if port.is_building() else _ship_action(port),
		_clearing_action(port),
	]
	for building: int in Building.ALL:
		actions.append(_building_action(building, port))
	_actions.show_actions(actions)
	_status.text = _describe(port, actions[0])
	_progress.visible = port.is_building()
	_progress.value = 1.0 - port.build_time_left / port.ship_build_time(_balance)


func _ship_action(port: Port) -> BarAction:
	var action := BarAction.create(
		SHIP, "Navire", SHIP_ICON,
		"Un navire de plus, en %s" % Countdown.text(port.ship_build_time(_balance)),
		ConstructionSystem.build_order(port.id)
	)
	action.ask_price(_balance.ship_cost, _view)
	if not _view.has_fleet_room():
		action.refusal = (
			"Flotte pleine : %d navires au maximum" % _view.players[_view.player_id].max_ships
		)
	return action


func _cancel_action(port: Port) -> BarAction:
	var action := BarAction.create(
		CANCEL, "Navire", SHIP_ICON, "Annuler la construction rend les ressources",
		ConstructionSystem.cancel_order(port.id)
	)
	action.note = "Annuler"
	return action


func _clearing_action(port: Port) -> BarAction:
	var action := BarAction.create(
		ClearingSystem.CLEAR, "Défricher", Portraits.CLEARING,
		"Couper les arbres autour du port : %d bois et un terrain à bâtir" % _balance.clearing_wood,
		ClearingSystem.clear_order(_builder_id)
	)
	action.note = "+%d bois" % _balance.clearing_wood
	if not port.has_land_to_clear(_view.settlers_of(port.id), _balance):
		action.note = "terminé"
		action.refusal = "Tout est déjà défriché autour de ce port"
	elif _builder_id == 0:
		action.refusal = NO_SETTLERS
	return action


func _building_action(building: int, port: Port) -> BarAction:
	var action := BarAction.create(
		BuildingSystem.ORDERS[building],
		Building.NAMES[building],
		Portraits.BUILDINGS[building][_view.players[port.owner_id].faction],
		_describe_effect(building),
		BuildingSystem.build_order(_builder_id, building)
	)
	var limit: int = _balance.building_limit(building)
	var count: int = port.buildings.count(building)
	if count >= limit:
		action.note = "construit" if limit == 1 else "%d/%d" % [count, limit]
		action.refusal = "Ce port l'a déjà" if limit == 1 else "%d par port au maximum" % limit
		return action
	for unit: Settlers in _view.settlers_of(port.id):
		count += int(unit.building == building)
	if count >= limit:
		action.note = "en chantier"
		action.refusal = "Des colons y travaillent"
		return action
	action.ask_price(_balance.building_cost(building), _view)
	if port.free_plots(_view.settlers_of(port.id)) <= 0:
		action.refusal = "Il faut d'abord défricher un terrain"
	elif _builder_id == 0:
		action.refusal = NO_SETTLERS
	return action


func _describe_effect(building: int) -> String:
	match building:
		Building.WAREHOUSE:
			return "%d places de plus pour chaque ressource" % _balance.warehouse_stockpile
		Building.SHIPYARD:
			return "Un navire en %s au lieu de %s" % [
				Countdown.text(_balance.shipyard_build_time),
				Countdown.text(_balance.ship_build_time),
			]
		Building.HOUSE:
			return "Une unité de colons de plus dans ce port, %d maisons au maximum" % _balance.max_houses
	return "Un canon de plus pour défendre le port"


func _describe(port: Port, ship_action: BarAction) -> String:
	if port.is_building():
		return "Navire prêt dans %s" % Countdown.text(port.build_time_left)
	if not ship_action.refusal.is_empty():
		return ship_action.refusal
	return "Flotte : %d/%d navires" % [
		_view.fleet_places_used(), _view.players[_view.player_id].max_ships
	]
