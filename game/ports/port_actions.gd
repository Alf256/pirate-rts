class_name PortActions
extends Control
## Ce que peut faire le port sélectionné, par groupes : construire un navire ou un bâtiment,
## agrandir le port, exploiter une ressource et, s'il est devenu un Fort ou si c'est un village,
## commander ses soldats. Un village y donne aussi ses fêtes.
## Ce qui est bâti ailleurs a son propre menu.
## Le joueur désigne ensuite la place ou le gisement. Une extension du port a déjà la sienne.

signal order_given(order: Order)
signal place_wanted(building: int, port_id: int)
signal deposit_wanted(goods: int, port_id: int)

enum Group { BUILD, EXTEND, HARVEST, SOLDIERS }

const SHIP: StringName = ConstructionSystem.BUILD
const CANCEL: StringName = ConstructionSystem.CANCEL
const UPGRADE_PORT: StringName = UpgradeSystem.UPGRADE_PORT
## Un bouton par exploitation, du plus utile au départ au plus précieux.
const OPENINGS: Dictionary[int, StringName] = {
	Goods.FOOD: &"open_field",
	Goods.STONE: &"open_quarry",
	Goods.SPICES: &"open_plantation",
	Goods.FURS: &"open_trappers_camp",
	Goods.GOLD: &"open_mine",
}
const UNDER_WAY: String = "Des ouvriers y travaillent"
## Ce qui est bâti s'améliore depuis son propre menu.
const IMPROVE_BUILDING: String = "Déjà bâti : cliquez dessus pour l'améliorer"
const BUILT: String = "Déjà bâti"
const IMPROVE_FORT: String = "Déjà bâti : améliorez-le dans « Soldats »"
const IMPROVE_EXPLOITATION: String = "Déjà bâtie : cliquez dessus pour l'améliorer"
const SHIP_ICON: Texture2D = preload("res://assets/hud/ship.png")
const FEAST_ICON: Texture2D = preload("res://assets/hud/actions/feast_islander.png")

var _balance := Balance.new()
var _view: PlayerView
var _port_id: int = 0
var _group: int = Group.BUILD
## Actions de chaque groupe.
var _offers: Dictionary[int, Array] = {}

@onready var _actions: ActionRing = %Actions
@onready var _status: Label = %Status
@onready var _progress: ProgressBar = %Progress
## Dans l'ordre de `Group`.
@onready var _tabs: Array[Node] = (%Groups as Control).get_children()


func _ready() -> void:
	_actions.order_given.connect(_on_order_given)
	for group: int in _tabs.size():
		(_tabs[group] as Button).pressed.connect(show_group.bind(group))


func show_view(view: PlayerView) -> void:
	_view = view
	_balance = view.balance()
	_refresh()


## 0 : aucun port sélectionné.
func show_selected(port_id: int) -> void:
	if port_id != _port_id:
		_group = Group.BUILD
	_port_id = port_id
	_refresh()


func show_group(group: int) -> void:
	_group = group
	_refresh()


## Montre le groupe où se trouve cette action et renvoie son bouton, ou rien.
func button_for(key: StringName) -> ActionButton:
	for group: int in _offers:
		if _offers[group].any(func(action: BarAction) -> bool: return action.key == key):
			show_group(group)
			return _actions.button_for(key)
	return null


## Il grandit avec le nombre d'actions.
func ring_size() -> Vector2:
	return _actions.get_combined_minimum_size()


## Un bâtiment attend que le joueur choisisse sa place, une exploitation son gisement.
func _on_order_given(order: Order) -> void:
	if order.type == OpeningSystem.OPEN:
		deposit_wanted.emit(order.goods, _port_id)
	elif order.type in BuildingSystem.ORDERS.values() and not PortExtension.is_extension(
		BuildingSystem.ORDERS.find_key(order.type), _is_village()
	):
		place_wanted.emit(BuildingSystem.ORDERS.find_key(order.type), _port_id)
	else:
		for sent: Order in BarracksActions.orders_for(_view, _view.ports[_port_id], order):
			order_given.emit(sent)


func _refresh() -> void:
	var port: Port = _view.ports.get(_port_id) if _view != null else null
	visible = port != null
	if port == null:
		return
	var ship: BarAction = _cancel_action(port) if port.is_building() else _ship_action(port)
	var buildings: Array[BarAction] = [ship]
	var extensions: Array[BarAction] = [
		BuildingActions.upgrade(_view, port, Building.NONE, port.position, port.level),
	]
	var offered: Array[int] = Building.of_player(
		_view.balance(), port.owner_id, _view.players[port.owner_id].faction
	)
	if port.buildings.any(Building.is_lighthouse):
		# Un port pris garde le phare de l'autre camp.
		offered.erase(Building.LIGHTHOUSE)
		offered.erase(Building.WRECKERS_LIGHT)
	for building: int in offered:
		if PortExtension.is_extension(building, _is_village()):
			extensions.append(_building_action(building, port))
		elif not Building.is_exploitation(building) and not port.has_building(building):
			buildings.append(_building_action(building, port))
	_offers = {Group.BUILD: buildings, Group.HARVEST: _opening_actions(port)}
	var is_village: bool = _is_village()
	if is_village:
		# Rien ne prolonge un village : son niveau se choisit avec ses bâtiments.
		buildings.insert(1, _feast_action(port))
		buildings.append_array(extensions)
	else:
		_offers[Group.EXTEND] = extensions
	if is_village or port.has_building(Building.FORT):
		_offers[Group.SOLDIERS] = BarracksActions.of(_view, port, Building.FORT)
	if not _offers.has(_group):
		# Le Fort est détruit.
		_group = Group.BUILD
	_actions.show_actions(_offers[_group])
	for group: int in _tabs.size():
		(_tabs[group] as Button).visible = _offers.has(group)
		(_tabs[group] as Button).set_pressed_no_signal(group == _group)
	_status.text = (
		"Unités : %d/%d" % [
			SoldiersSystem.count_of(_view.soldiers, _view.player_id),
			_balance.max_soldiers_of(_view.player_id),
		] if _group == Group.SOLDIERS and is_village else
		"Fort niveau %d : %s" % [
			port.building_level(Building.FORT),
			BarracksActions.count_text(BarracksActions.units_near(_view, port)),
		] if _group == Group.SOLDIERS and BarracksActions.recruits_in(_view, Building.FORT)
		else _describe(port, ship)
	)
	_progress.visible = port.is_building()
	_progress.value = port.build_progress()


func _opening_actions(port: Port) -> Array[BarAction]:
	# Sans bois, rien ne se bâtit : la scierie d'abord.
	var actions: Array[BarAction] = [
		_building_action(Building.SAWMILL, port), _building_action(Building.FISHING_HUT, port),
	]
	var faction: int = _view.players[port.owner_id].faction
	for goods: int in OPENINGS:
		if Deposit.can_open(goods, faction):
			actions.append(_opening_action(port, goods, faction))
	return actions


func _opening_action(port: Port, goods: int, faction: int) -> BarAction:
	var action := BarAction.create(
		OPENINGS[goods], ExploitationActions.short_title(goods, faction),
		Portraits.exploitation(goods, faction),
		"%s : %s\nTravaux : %s" % [
			Deposit.title(goods, faction),
			ExploitationActions.training_text(_balance)
				if Deposit.is_training_camp(goods, faction)
				else "%s toutes les %s" % [
					GoodsNames.counted(goods, 1), Countdown.text(_balance.harvest_time)
				],
			Countdown.text(_balance.work_time_of(port, _balance.opening_time)),
		],
		OpeningSystem.open_order(port.id, goods)
	)
	if goods in port.opened and goods in port.harvestable:
		action.note = "construit"
		action.refusal = BUILT if _is_village() else IMPROVE_EXPLOITATION
	elif goods not in port.harvestable:
		action.note = "hors portée"
		action.refusal = "Aucun gisement à portée de ce port"
	elif not OpeningSystem.is_needed(port, _view.worksites_of(port.id), goods):
		action.note = "en chantier"
		action.refusal = UNDER_WAY
	else:
		action.ask_works_price(_balance.opening_cost, _view, port)
	return action


func _ship_action(port: Port) -> BarAction:
	var action := BarAction.create(
		SHIP, "Navire", _ship_icon(),
		"%s : un petit navire de plus, en %s. Avec de l'expérience, il deviendra un gros navire" % [
			ShipClass.SMALL_NAMES[ShipType.of_faction(_view.players[port.owner_id].faction)],
			Countdown.text(port.ship_build_time(_balance)),
		],
		ConstructionSystem.build_order(port.id)
	)
	action.ask_price(_balance.ship_cost, _view, port)
	if not _view.has_fleet_room():
		action.refusal = ConstructionSystem.fleet_full_text(
			_view.players[_view.player_id].max_ships
		)
	return action


func _feast_action(port: Port) -> BarAction:
	var action := BarAction.create(
		FeastSystem.HOLD, "Fête", FEAST_ICON,
		"Tout le village danse pendant %s, puis vous gagnez %d points\nPerdue si le village est pris avant la fin" % [
			Countdown.text(_balance.feast_time), _balance.feast_points
		],
		FeastSystem.hold_order(port.id)
	)
	if port.is_feasting():
		action.note = Countdown.text(port.feast_time_left)
		action.refusal = FeastSystem.UNDER_WAY
	else:
		action.ask_price(_balance.feast_cost, _view, port)
	return action


func _cancel_action(port: Port) -> BarAction:
	var action := BarAction.create(
		CANCEL, "Navire", _ship_icon(), "Annuler la construction rend les ressources",
		ConstructionSystem.cancel_order(port.id)
	)
	action.note = "Annuler"
	return action


func _building_action(building: int, port: Port) -> BarAction:
	var action := BarAction.create(
		BuildingSystem.ORDERS[building],
		BuildingActions.title(building, _faction()),
		Portraits.building(building, _view.players[port.owner_id].faction),
		_describe_effect(port, building),
		BuildingSystem.build_order(port.id, building, Vector2.ZERO)
	)
	var limit: int = _balance.building_limit(building)
	var count: int = port.buildings.count(building)
	if count >= limit:
		action.note = "construit" if limit == 1 else "%d/%d" % [count, limit]
		action.refusal = IMPROVE_BUILDING if limit == 1 else "%d par port au maximum" % limit
		if building == Building.FORT:
			action.refusal = IMPROVE_FORT
		elif _is_village() and Building.is_exploitation(building):
			action.refusal = BUILT
		return action
	if count + BuildingSystem.sites_for(_view.worksites_of(port.id), building) >= limit:
		action.note = "en chantier"
		action.refusal = UNDER_WAY
		return action
	action.ask_works_price(
		_balance.building_cost(building), _view, port, building == Building.SAWMILL
	)
	return action


func _describe_effect(port: Port, building: int) -> String:
	if Building.PRODUCTS.has(building):
		return BuildingActions.describe_level(_view, building, 1)
	if Building.UNIQUE.has(building):
		return "%s\n%s" % [Building.NAMES[building], BuildingActions.describe_level(_view, building, 1)]
	if building == Building.TRADING_POST:
		return (
			"Comptoir commercial : la métropole y commande vos ressources"
			+ "\nSon navire vient les chercher contre de l'or"
		)
	if building == Building.SMUGGLERS_POST:
		return "Comptoir pirate : garde les épices, fourrures et rhum pris à l'abordage\n%s" % (
			BuildingActions.describe_level(_view, building, 1)
		)
	if building == Building.LIGHTHOUSE:
		return "Phare : à bâtir au bord de l'eau, à %d unités du port au plus\n%s" % [
			roundi(_balance.building_reach(building)), BuildingActions.describe_light(_balance, 1)
		]
	if Building.is_barracks(building):
		var effect: String = BarracksActions.describe(_balance, building, 1, _faction())
		if building != Building.BARRACKS[_faction()]:
			return "%s : %s" % [Building.NAMES[building], effect.to_lower()]
		return "%s : recrute, arme et complète vos soldats\n%s" % [Building.NAMES[building], effect]
	match building:
		Building.WAREHOUSE:
			return "%d places de plus pour chaque ressource" % _balance.warehouse_stockpile[0]
		Building.SHIPYARD:
			return "Un navire en %s au lieu de %s" % [
				Countdown.text(_balance.ship_build_time_at(_view.player_id, 1)),
				Countdown.text(_balance.ship_build_time_at(_view.player_id, 0)),
			]
		Building.SAWMILL:
			return (
				"Scierie : à poser près des arbres. Elle les abat seule et donne 1 bois toutes les %s"
				+ "\nIl lui faut %d arbres par cargaison\nTravaux : %s"
			) % [
				Countdown.text(_balance.sawmill_time), _balance.trees_per_load,
				Countdown.text(_balance.building_time_of(port, building)),
			]
		Building.FISHING_HUT:
			return (
				"%s : à bâtir au bord de l'eau, à %d unités du port au plus"
				+ "\nElle pêche seule et donne 1 nourriture toutes les %s\nTravaux : %s"
			) % [
				Building.title(building, _faction()), roundi(_balance.building_reach(building)),
				Countdown.text(_balance.whole_loading_time(Goods.FOOD)),
				Countdown.text(_balance.building_time_of(port, building)),
			]
	return "Un canon de plus contre les navires et les soldats"


## Un village montre sa pirogue : il ne construit pas de trois-mâts.
func _ship_icon() -> Texture2D:
	if not _is_village():
		return SHIP_ICON
	return Portraits.ship(ShipType.PIROGUE, Faction.ISLANDER, ShipClass.SMALL)


func _is_village() -> bool:
	return Barracks.is_village_of(_view.balance(), _view.player_id)


func _faction() -> int:
	return _view.players[_view.player_id].faction


func _describe(port: Port, ship_action: BarAction) -> String:
	if port.is_feasting():
		return "Fête au village : encore %s" % Countdown.text(port.feast_time_left)
	if port.is_building():
		var porters: Porters = _view.porters_for(port, Building.SHIPYARD)
		if porters != null and porters.is_supplying():
			return "Navire : %s %s apporte les ressources" % [
				"un" if _is_village() else "une", Cart.title(_faction())
			]
		return "Navire prêt dans %s" % Countdown.text(port.build_time_left)
	if _view.farm_carts.values().any(func(cart: FarmCart) -> bool:
		return cart.port_id == port.id and cart.goods == Goods.WOOD and cart.is_short
	):
		return "Scierie : plus assez d'arbres, elle attend qu'ils repoussent"
	if not ship_action.refusal.is_empty():
		return ship_action.refusal
	return "Flotte : %d/%d navires" % [
		_view.fleet_places_used(), _view.players[_view.player_id].max_ships
	]
