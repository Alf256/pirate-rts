class_name PortActions
extends Control
## Ce que peut faire le port sélectionné, en quatre groupes : construire un navire ou un
## bâtiment, agrandir le port, exploiter une ressource, améliorer ou réparer la ville.
## L'unité de colons choisie fait le travail ; le joueur désigne ensuite la place ou le
## gisement. Une extension du port a déjà la sienne.

signal order_given(order: Order)
signal place_wanted(building: int, settlers_id: int)
signal deposit_wanted(goods: int, settlers_id: int)

enum Group { BUILD, EXTEND, HARVEST, UPGRADE }

const SHIP: StringName = ConstructionSystem.BUILD
const CANCEL: StringName = ConstructionSystem.CANCEL
const HARBOUR_LIGHT: StringName = LightSystem.BUILD_HARBOUR_LIGHT
const UPGRADE_PORT: StringName = UpgradeSystem.UPGRADE_PORT
## Un bouton par bâtiment à améliorer.
const UPGRADES: Dictionary[int, StringName] = {
	Building.WAREHOUSE: &"upgrade_warehouse",
	Building.SHIPYARD: &"upgrade_shipyard",
	Building.TOWER: &"upgrade_tower",
	Building.HOUSE: &"upgrade_house",
	Building.DISTILLERY: &"upgrade_distillery",
	Building.CLOTH_WORKSHOP: &"upgrade_cloth_workshop",
	Building.POWDER_MILL: &"upgrade_powder_mill",
	Building.FUR_HOUSE: &"upgrade_fur_house",
	Building.MISSION: &"upgrade_mission",
	Building.TAVERN: &"upgrade_tavern",
	Building.MUSKETEERS_HALL: &"upgrade_musketeers_hall",
	Building.PRESIDIO: &"upgrade_presidio",
	Building.TRADING_POST: &"upgrade_trading_post",
	Building.ROYAL_ARSENAL: &"upgrade_royal_arsenal",
	Building.MINT: &"upgrade_mint",
	Building.WRECKERS_LIGHT: &"upgrade_wreckers_light",
	Building.LIGHTHOUSE: &"upgrade_lighthouse",
}
## Un bouton par bâtiment abîmé, à la place de son amélioration.
const REPAIRS: Dictionary[int, StringName] = {
	Building.WAREHOUSE: &"repair_warehouse",
	Building.SHIPYARD: &"repair_shipyard",
	Building.TOWER: &"repair_tower",
	Building.HOUSE: &"repair_house",
	Building.DISTILLERY: &"repair_distillery",
	Building.CLOTH_WORKSHOP: &"repair_cloth_workshop",
	Building.POWDER_MILL: &"repair_powder_mill",
	Building.FUR_HOUSE: &"repair_fur_house",
	Building.MISSION: &"repair_mission",
	Building.TAVERN: &"repair_tavern",
	Building.MUSKETEERS_HALL: &"repair_musketeers_hall",
	Building.PRESIDIO: &"repair_presidio",
	Building.TRADING_POST: &"repair_trading_post",
	Building.ROYAL_ARSENAL: &"repair_royal_arsenal",
	Building.MINT: &"repair_mint",
	Building.WRECKERS_LIGHT: &"repair_wreckers_light",
	Building.LIGHTHOUSE: &"repair_lighthouse",
	Building.SAWMILL: &"repair_sawmill",
}
## Un bouton par exploitation, du plus utile au départ au plus précieux.
const OPENINGS: Dictionary[int, StringName] = {
	Goods.FOOD: &"open_field",
	Goods.STONE: &"open_quarry",
	Goods.SPICES: &"open_plantation",
	Goods.FURS: &"open_trappers_camp",
	Goods.GOLD: &"open_mine",
}
## Noms trop longs pour un bouton : son infobulle les donne en entier.
const SHORT_NAMES: Dictionary[int, String] = {
	Building.MUSKETEERS_HALL: "Caserne",
	Building.PRESIDIO: "Caserne",
	Building.FUR_HOUSE: "Fourrures",
	Building.TRADING_POST: "Comptoir",
	Building.ROYAL_ARSENAL: "Arsenal",
	Building.MINT: "Monnaies",
	Building.WRECKERS_LIGHT: "Phare",
}
const NO_SETTLERS: String = "Tous les colons de ce port travaillent déjà"
const SHIP_ICON: Texture2D = preload("res://assets/hud/ship.png")

var _balance := Balance.new()
var _view: PlayerView
var _port_id: int = 0
var _builder_id: int = 0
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


## Unité de colons qui travaillera, ou 0 si toutes sont prises.
func set_builder(settlers_id: int) -> void:
	_builder_id = settlers_id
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
		deposit_wanted.emit(order.goods, _builder_id)
	elif order.type in BuildingSystem.ORDERS.values() and not PortExtension.is_extension(
		BuildingSystem.ORDERS.find_key(order.type)
	):
		place_wanted.emit(BuildingSystem.ORDERS.find_key(order.type), _builder_id)
	else:
		order_given.emit(order)


func _refresh() -> void:
	var port: Port = _view.ports.get(_port_id) if _view != null else null
	visible = port != null
	if port == null:
		return
	var ship: BarAction = _cancel_action(port) if port.is_building() else _ship_action(port)
	var buildings: Array[BarAction] = [ship]
	var extensions: Array[BarAction] = [
		_upgrade_action(port, Building.NONE, port.position, port.level),
	]
	var upgrades: Array[BarAction] = []
	var offered: Array[int] = Building.of_faction(_view.players[port.owner_id].faction)
	for building: int in port.buildings:
		# Un port pris garde le bâtiment unique, la caserne et le phare de l'autre camp.
		if Building.is_lighthouse(building):
			offered.erase(Building.LIGHTHOUSE)
			offered.erase(Building.WRECKERS_LIGHT)
		if Building.is_barracks(building):
			offered.erase(Building.BARRACKS.get(_view.players[port.owner_id].faction))
		if building not in offered:
			offered.append(building)
	for building: int in offered:
		if PortExtension.is_extension(building):
			extensions.append(_extension_action(port, building))
			continue
		if Building.is_exploitation(building):
			if _most_damaged(port, building) >= 0:
				upgrades.append(_repair_action(port, _most_damaged(port, building)))
			continue
		var index: int = _next_upgrade(port, building)
		if index < 0 or port.buildings.count(building) < _balance.building_limit(building):
			buildings.append(_building_action(building, port))
		var damaged: int = _most_damaged(port, building)
		if damaged >= 0:
			upgrades.append(_repair_action(port, damaged))
		elif index >= 0:
			upgrades.append(_upgrade_action(
				port, building, port.building_places[index], port.building_levels[index]
			))
	extensions.append(_harbour_light_action(port))
	_offers = {
		Group.BUILD: buildings, Group.EXTEND: extensions, Group.HARVEST: _opening_actions(port),
		Group.UPGRADE: upgrades,
	}
	_actions.show_actions(_offers[_group])
	for group: int in _tabs.size():
		(_tabs[group] as Button).set_pressed_no_signal(group == _group)
	_status.text = _describe(port, ship)
	_progress.visible = port.is_building()
	_progress.value = port.build_progress()


## Un seul bouton : la bâtir, puis l'améliorer, ou la réparer si elle est abîmée.
func _extension_action(port: Port, building: int) -> BarAction:
	var index: int = port.buildings.find(building)
	if index < 0:
		return _building_action(building, port)
	if port.damage_of(index) > 0.0:
		return _repair_action(port, index)
	return _upgrade_action(port, building, port.building_places[index], port.building_levels[index])


func _opening_actions(port: Port) -> Array[BarAction]:
	# Sans bois, rien ne se bâtit : la scierie d'abord.
	var actions: Array[BarAction] = [_building_action(Building.SAWMILL, port)]
	var faction: int = _view.players[port.owner_id].faction
	for goods: int in OPENINGS:
		if Goods.can_harvest(faction, goods):
			actions.append(_opening_action(port, goods))
	return actions


func _opening_action(port: Port, goods: int) -> BarAction:
	var action := BarAction.create(
		OPENINGS[goods],
		# Trop long pour un bouton : son infobulle le donne en entier.
		"Trappeurs" if goods == Goods.FURS else Deposit.EXPLOITATIONS[goods],
		Portraits.EXPLOITATIONS[goods],
		"%s : %s toutes les %s, puis plus besoin de colons\nTravail des colons : %s" % [
			Deposit.EXPLOITATIONS[goods], GoodsNames.counted(goods, 1),
			Countdown.text(_balance.harvest_time),
			Countdown.text(_balance.work_time_of(_view.player_id, _balance.opening_time)),
		],
		OpeningSystem.open_order(_builder_id, goods)
	)
	if goods not in port.harvestable:
		action.note = "hors portée"
		action.refusal = "Aucun gisement à portée de ce port"
	elif not OpeningSystem.is_wild(port, goods):
		action.note = "bâti"
		action.refusal = "Ce port l'a déjà"
	elif not OpeningSystem.is_needed(port, _view.settlers_of(port.id), goods):
		action.note = "en chantier"
		action.refusal = "Des colons y travaillent"
	else:
		action.ask_price(_balance.opening_cost, _view)
		if _builder_id == 0:
			action.refusal = NO_SETTLERS
	return action


func _ship_action(port: Port) -> BarAction:
	var action := BarAction.create(
		SHIP, "Navire", SHIP_ICON,
		"%s : un petit navire de plus, en %s. Avec de l'expérience, il deviendra un gros navire" % [
			ShipClass.SMALL_NAMES[ShipType.of_faction(_view.players[port.owner_id].faction)],
			Countdown.text(port.ship_build_time(_balance)),
		],
		ConstructionSystem.build_order(port.id)
	)
	action.ask_price(_balance.ship_cost, _view)
	if not _view.has_fleet_room():
		action.refusal = ConstructionSystem.fleet_full_text(
			_view.players[_view.player_id].max_ships
		)
	return action


func _cancel_action(port: Port) -> BarAction:
	var action := BarAction.create(
		CANCEL, "Navire", SHIP_ICON, "Annuler la construction rend les ressources",
		ConstructionSystem.cancel_order(port.id)
	)
	action.note = "Annuler"
	return action


func _title_of(building: int) -> String:
	return SHORT_NAMES.get(building, Building.NAMES[building])


func _building_action(building: int, port: Port) -> BarAction:
	var action := BarAction.create(
		BuildingSystem.ORDERS[building],
		_title_of(building),
		Portraits.building(building, _view.players[port.owner_id].faction),
		_describe_effect(building),
		BuildingSystem.build_order(_builder_id, building, Vector2.ZERO)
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
	action.ask_price(
		_balance.building_cost(building), _view, building == Building.SAWMILL
	)
	if _builder_id == 0:
		action.refusal = NO_SETTLERS
	return action


## Rang de l'exemplaire à améliorer, ou -1 s'il n'y en a aucun : le moins avancé,
## et plutôt un autre que celui où des colons travaillent.
func _next_upgrade(port: Port, building: int) -> int:
	var best: int = -1
	var best_rank: int = 0
	for index: int in port.buildings.size():
		if port.buildings[index] != building:
			continue
		var rank: int = port.building_levels[index]
		if UpgradeSystem.is_under_way(_view.settlers_of(port.id), port.building_places[index]):
			rank += Balance.MAX_LEVEL
		if best < 0 or rank < best_rank:
			best = index
			best_rank = rank
	return best


## Rang de l'exemplaire le plus abîmé, ou -1 si tous sont intacts.
func _most_damaged(port: Port, building: int) -> int:
	var worst: int = -1
	for index: int in port.buildings.size():
		if port.buildings[index] == building and port.damage_of(index) > 0.0 and (
			worst < 0 or port.damage_of(index) > port.damage_of(worst)
		):
			worst = index
	return worst


func _repair_action(port: Port, index: int) -> BarAction:
	var building: int = port.buildings[index]
	var place: Vector2 = port.building_places[index]
	var lost: float = port.damage_of(index)
	var solidity: float = _balance.building_solidity(port.owner_id, port.building_levels[index])
	var action := BarAction.create(
		REPAIRS[building],
		"Réparer",
		Portraits.building(building, _view.players[port.owner_id].faction),
		"%s : solidité %d/%d\nTravail des colons : %s" % [
			Building.NAMES[building],
			ceili(solidity - lost), roundi(solidity),
			Countdown.text(lost / _balance.building_repair_per_second),
		],
		BuildingRepairSystem.repair_order(_builder_id, place)
	)
	if UpgradeSystem.is_under_way(_view.settlers_of(port.id), place):
		action.note = "en travaux"
		action.refusal = "Des colons y travaillent"
		return action
	action.ask_price(_balance.building_repair_price(lost), _view)
	if _builder_id == 0:
		action.refusal = NO_SETTLERS
	return action


## Le feu de port se bâtit une fois pour toutes, sur le port lui-même.
func _harbour_light_action(port: Port) -> BarAction:
	var action := BarAction.create(
		HARBOUR_LIGHT, "Feu de port", Portraits.building(Building.LIGHTHOUSE, Faction.PIRATE),
		"Feu de port : la nuit, ce port voit aussi loin que le jour, contre 1 huile de baleine"
		+ "\nTravail des colons : %s" % Countdown.text(
			_balance.work_time_of(_view.player_id, _balance.building_time)
		),
		LightSystem.harbour_light_order(_builder_id)
	)
	if port.has_harbour_light:
		action.note = "éteint" if port.is_harbour_light_out else "construit"
		action.refusal = "Ce port l'a déjà"
	elif port.level < _balance.harbour_light_level:
		action.note = "port niv. %d" % _balance.harbour_light_level
		action.refusal = "Il faut un port de niveau %d" % _balance.harbour_light_level
	elif UpgradeSystem.is_under_way(_view.settlers_of(port.id), port.position):
		action.note = "en travaux"
		action.refusal = "Des colons y travaillent"
	else:
		action.ask_price(_balance.harbour_light_cost, _view)
		if _builder_id == 0:
			action.refusal = NO_SETTLERS
	return action


## `Building.NONE` : le port lui-même.
func _upgrade_action(port: Port, building: int, place: Vector2, level: int) -> BarAction:
	var is_port: bool = building == Building.NONE
	var faction: int = _view.players[port.owner_id].faction
	var title: String = "Port" if is_port else _title_of(building)
	var action := BarAction.create(
		UPGRADE_PORT if is_port else UPGRADES[building],
		title,
		Portraits.PORTS[faction] if is_port else Portraits.building(building, faction),
		"",
		UpgradeSystem.port_order(_builder_id) if is_port
			else UpgradeSystem.building_order(_builder_id, place)
	)
	if level >= Balance.MAX_LEVEL:
		action.effect = _describe_level(building, level)
		action.level = level
		action.note = "maximum"
		action.refusal = "Niveau maximum"
		return action
	action.level = level + 1
	action.effect = "%s\nAujourd'hui : %s\nTravail des colons : %s" % [
		_describe_level(building, level + 1),
		_describe_level(building, level).to_lower(),
		Countdown.text(
			_balance.work_time_of(_view.player_id, _balance.upgrade_time[level - 1])
		),
	]
	if UpgradeSystem.is_under_way(_view.settlers_of(port.id), place):
		action.note = "en travaux"
		action.refusal = "Des colons y travaillent"
		return action
	action.ask_price(_balance.upgrade_cost(building, level), _view)
	if _builder_id == 0:
		action.refusal = NO_SETTLERS
	return action


## Effet d'un bâtiment, ou du port, à ce niveau.
func _describe_level(building: int, level: int) -> String:
	if Building.PRODUCTS.has(building):
		return _describe_refining(building, level)
	if Building.UNIQUE.has(building):
		return _describe_unique(building, level)
	match building:
		Building.WAREHOUSE:
			return "%d places de plus pour chaque ressource" % _balance.warehouse_stockpile[level - 1]
		Building.SHIPYARD:
			return "Un navire en %s" % Countdown.text(
				_balance.ship_build_time_at(_view.player_id, level)
			)
		Building.TOWER:
			var cannons: int = _balance.tower_cannons[level - 1]
			return "%d canon%s de plus" % [cannons, "s" if cannons > 1 else ""]
		Building.HOUSE:
			var gain: int = roundi(_balance.house_harvest_speed[level - 1] * 100.0)
			var lodged: String = "Une unité de colons de plus"
			return lodged if gain == 0 else (
				"%s, et récolte du port %d %% plus rapide" % [lodged, gain]
			)
		Building.TRADING_POST:
			return "La métropole paie chaque commande %d or de plus que ses cargaisons" % (
				_balance.trading_post_profit[level - 1]
			)
		Building.LIGHTHOUSE:
			return _describe_light(level)
		Building.MUSKETEERS_HALL, Building.PRESIDIO, Building.TAVERN:
			return BarracksMenu.describe(_balance, building, level)
	var settlers: int = level + _balance.skill_bonus(_view.player_id, &"settlers")
	return "%d places par ressource, %d unité%s de colons, tirs à %s dégâts" % [
		_balance.stockpile_limit(level) + _balance.skill_bonus(_view.player_id, &"stockpile"),
		settlers, "s" if settlers > 1 else "",
		String.num(_balance.port_cannon_damage_at(level)).trim_suffix(".0").replace(".", ","),
	]


func _describe_refining(building: int, level: int) -> String:
	var product: int = Building.PRODUCTS[building]
	return "%s → %s, en %s" % [
		Cost.text(_balance.recipe(product, _view.players[_view.player_id].faction)),
		GoodsNames.counted(product, 1),
		Countdown.text(_balance.refining_time_at(_view.player_id, level)),
	]


func _describe_unique(building: int, level: int) -> String:
	match building:
		Building.FUR_HOUSE:
			return "%d points de plus pour chaque fourrure exportée" % (
				_balance.fur_house_points[level - 1]
			)
		Building.MISSION:
			return "La mine d'or de ce port produit %d %% plus vite" % roundi(
				_balance.mission_gold_speed[level - 1] * 100.0
			)
		Building.ROYAL_ARSENAL:
			var discount: int = _balance.royal_arsenal_discount[level - 1]
			return (
				"Un navire proche peut y changer un module déjà posé"
				+ "\nTout module y coûte %d ressource%s de moins" % [
					discount, "s" if discount > 1 else ""
				]
			)
		Building.MINT:
			return "1 or remplace %d ressources manquantes dans n'importe quel prix" % (
				_balance.mint_gold_worth[level - 1]
			)
	return "%s\nLes navires ennemis à moins de %d unités sont %d %% plus lents" % [
		_describe_light(level),
		roundi(_balance.wreckers_light_range[level - 1]),
		roundi(_balance.wreckers_light_slowdown * 100.0),
	]


func _describe_light(level: int) -> String:
	return "Voit à %d unités ; la nuit, il brûle 1 huile de baleine et tous voient son feu" % roundi(
		_balance.lighthouse_vision[level - 1]
	)


func _describe_effect(building: int) -> String:
	if Building.PRODUCTS.has(building):
		return _describe_refining(building, 1)
	if Building.UNIQUE.has(building):
		return "%s\n%s" % [Building.NAMES[building], _describe_unique(building, 1)]
	if building == Building.TRADING_POST:
		return (
			"Comptoir commercial : la métropole y commande vos ressources"
			+ "\nSon navire vient les chercher contre de l'or"
		)
	if building == Building.LIGHTHOUSE:
		return "Phare : à bâtir au bord de l'eau, à %d unités du port au plus\n%s" % [
			roundi(_balance.building_reach(building)), _describe_light(1)
		]
	if Building.is_barracks(building):
		return "%s : recrute, arme et complète vos soldats\n%s" % [
			Building.NAMES[building], BarracksMenu.describe(_balance, building, 1)
		]
	match building:
		Building.WAREHOUSE:
			return "%d places de plus pour chaque ressource" % _balance.warehouse_stockpile[0]
		Building.SHIPYARD:
			return "Un navire en %s au lieu de %s" % [
				Countdown.text(_balance.ship_build_time_at(_view.player_id, 1)),
				Countdown.text(_balance.ship_build_time_at(_view.player_id, 0)),
			]
		Building.HOUSE:
			return "Une unité de colons de plus dans ce port, %d maisons au maximum" % _balance.max_houses
		Building.SAWMILL:
			return (
				"Scierie : à poser près des arbres. Elle les abat seule et donne 1 bois toutes les %s"
				+ "\nIl lui faut %d arbres par cargaison\nTravail des colons : %s"
			) % [
				Countdown.text(_balance.sawmill_time), _balance.trees_per_load,
				Countdown.text(_balance.building_time_of(_view.player_id, building)),
			]
	return "Un canon de plus contre les navires et les soldats"


func _describe(port: Port, ship_action: BarAction) -> String:
	if port.is_building():
		var porters: Porters = _view.porters_for(port, Building.SHIPYARD)
		if porters != null and porters.is_supplying():
			return "Navire : une charrette apporte les ressources"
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
