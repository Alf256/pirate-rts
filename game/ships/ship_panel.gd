class_name ShipPanel
extends MarginContainer
## Navires sélectionnés : le détail d'un seul, ou une fiche pour chacun.

signal order_given(order: Order)

const CARD_SCENE: PackedScene = preload("res://game/ships/ship_card.tscn")
const CARDS_PER_LINE: int = 5
const REPAIR_ICON: Texture2D = preload("res://assets/hud/ship.png")
const NET_ICON: Texture2D = preload("res://assets/hud/net.svg")
const WHALEBOAT_ICON: Texture2D = preload("res://assets/hud/whaleboat.svg")
const CUT_ICON: Texture2D = preload("res://assets/hud/whale_oil.svg")
const RAFT_ICON: Texture2D = preload("res://assets/hud/raft.svg")
## Écart compris.
const CARD_WIDTH: float = 104.0

var _balance := Balance.new()
var _view: PlayerView
var _selected: Array[int] = []

## La ligne des canons, celle des munitions, puis les détails.
@onready var _single: VBoxContainer = %Single
@onready var _portrait: TextureRect = %Portrait
@onready var _name_editor: ShipNameEditor = %ShipNameEditor
@onready var _flagship: TextureRect = %Flagship
@onready var _level: Label = %Level
@onready var _hull: ProgressBar = %Hull
@onready var _hull_text: Label = %HullText
@onready var _hold: GoodsCounts = %Hold
@onready var _hold_text: Label = %HoldText
@onready var _modules: Label = %Modules
@onready var _module_choice: ModuleChoice = %ModuleChoice
@onready var _class_choice: ShipClassChoice = %ShipClassChoice
@onready var _upgrade_choice: ShipUpgradeChoice = %ShipUpgradeChoice
@onready var _gun_rack: GunRack = %GunRack
@onready var _magazine_rack: MagazineRack = %MagazineRack
@onready var _repair: ActionButton = %Repair
@onready var _whaleboats: ActionButton = %Whaleboats
@onready var _cards: HFlowContainer = %Cards


func _ready() -> void:
	_name_editor.order_given.connect(order_given.emit)
	_repair.chosen.connect(order_given.emit)
	_whaleboats.chosen.connect(order_given.emit)
	_module_choice.order_given.connect(order_given.emit)
	_gun_rack.order_given.connect(order_given.emit)
	_magazine_rack.order_given.connect(order_given.emit)
	_class_choice.order_given.connect(order_given.emit)
	_upgrade_choice.order_given.connect(order_given.emit)


func set_selected(ship_ids: Array[int]) -> void:
	_selected = ship_ids
	_name_editor.set_selected(ship_ids)
	_refresh()


func show_view(view: PlayerView) -> void:
	_view = view
	_balance = view.balance()
	_name_editor.show_view(view)
	_refresh()


func _refresh() -> void:
	var ships: Array[Ship] = []
	for ship_id: int in _selected:
		if _view != null and _view.ships.has(ship_id):
			ships.append(_view.ships[ship_id])
	visible = not ships.is_empty()
	_single.visible = ships.size() == 1
	_cards.visible = ships.size() > 1
	if _single.visible:
		_show_details(ships[0])
	elif _cards.visible:
		_show_cards(ships)


func _show_details(ship: Ship) -> void:
	_portrait.texture = (
		RAFT_ICON if ship.is_raft
		else Portraits.ship(
			ship.type, _view.faction_of(ship.owner_id), ship.ship_class
		)
	)
	_flagship.visible = ship.is_flagship
	_level.text = _describe_level(ship)
	var max_hull: float = _balance.max_hull_of(ship)
	_hull.value = ship.hull / max_hull
	_hull_text.text = "Coque %d/%d" % [ceili(ship.hull), roundi(max_hull)]
	if ship.is_raft:
		_hull.value = ship.rebuild_progress
		_hull_text.text = "Reconstruction %d %%" % floori(ship.rebuild_progress * 100.0)
	var aboard: Dictionary[int, String] = {}
	for goods: int in ship.hold:
		var count: int = ship.hold.count(goods)
		aboard[goods] = GoodsNames.NAMES[goods] + (" ×%d" % count if count > 1 else "")
	_hold.show_counts(aboard)
	var lines: PackedStringArray = []
	if ship.is_raft:
		lines.append("Intouchable, sans canons ni cale")
	elif ship.is_fishing_boat():
		lines.append(_describe_colony(ship))
	elif not ship.has_cargo:
		lines.append("Cale vide")
	if not ship.is_raft and _balance.gun_limit_of(ship) > 0:
		lines.append(GunRack.describe(_balance, ship))
	if ship.has_explorer:
		lines.append("Explorateur à bord")
	var soldiers: Soldiers = _view.soldiers_aboard(ship.id)
	if soldiers != null:
		lines.append("%s à bord" % Soldiers.describe(
			soldiers.count, soldiers.faction, soldiers.weapon
		))
	if ship.shaken > 0.0:
		lines.append("Équipage troublé : vise et aborde %d %% moins bien" % roundi(ship.shaken * 100.0))
	if ship.crew_rest > 0:
		lines.append("Équipage reposé : +%d %% de chance d'aborder" % roundi(
			UniqueBuilding.rested_crew_chance(_balance, ship) * 100.0
		))
	if ship.boarding_wait > 0.0:
		lines.append("Équipage repoussé, %d s" % ceili(ship.boarding_wait))
	if Lighthouse.is_slowed(_balance, _view.ports, ship):
		lines.append("Pris dans le feu des naufrageurs : %d %% plus lent" % roundi(
			_balance.wreckers_light_slowdown * 100.0
		))
	_whaleboats.visible = ship.ship_class == ShipClass.WHALER
	if _whaleboats.visible:
		_whaleboats.show_action(
			_whaleboats_action(ship) if ship.flensing == null else _cut_action(ship)
		)
		lines.append_array(_describe_boats(ship))
	elif ship.is_fishing_boat():
		_whaleboats.show()
		_whaleboats.show_action(_net_action(ship))
	_hold_text.text = "  ·  ".join(lines)
	_repair.show_action(_rebuild_action(ship) if ship.is_raft else _repair_action(ship))
	_module_choice.show_ship(ship, _view)
	_class_choice.show_ship(ship, _view)
	_gun_rack.show_ship(ship, _view)
	_magazine_rack.show_ship(ship, _view)
	_upgrade_choice.show_ship(ship, _balance)
	# La barre reste étroite : l'amélioration, gratuite, se choisit avant le module.
	if _upgrade_choice.visible:
		_module_choice.hide()
	_modules.text = _describe_modules(ship)


func _rebuild_action(ship: Ship) -> BarAction:
	var action := BarAction.create(
		FlagshipSystem.REBUILD, "Reconstruire", REPAIR_ICON,
		(
			"Votre navire amiral revient en %d s, avec son nom et son niveau mais sans ses modules.\n"
			+ "Sans payer, il se reconstruit aussi près d'un port, en %d s."
		) % [
			roundi(_balance.flagship_rebuild_time), roundi(_balance.flagship_free_rebuild_time)
		],
		FlagshipSystem.rebuild_order(ship.id)
	)
	if ship.is_rebuild_paid:
		action.note = "payé"
		action.refusal = "Laissez le radeau près d'un port"
		return action
	var port: Port = ModuleSystem.port_near(_balance, ship, _view.own_ports())
	action.ask_price(_balance.flagship_rebuild_cost, _view, port)
	if port == null:
		action.refusal = "Amenez le radeau près d'un de vos ports"
	return action


func _describe_colony(ship: Ship) -> String:
	var port: Port = FishingSystem.port_of(_view.ports, ship)
	return "Sans canon ni cale" + ("" if port == null else "  ·  pêche pour %s" % port.port_name)


## La chance est celle d'un lancer à cet instant.
func _net_action(ship: Ship) -> BarAction:
	var shoal: FishShoal = _view.shoals.get(ship.shoal_id)
	var action := BarAction.create(
		FishingSystem.CAST, "Filet", NET_ICON,
		(
			"Touche H. Lance le filet sur le banc que suit la barque, pour %d nourriture. La bonne"
			+ " distance est entre %d et %d unités, entre les deux cercles : hors de là, la chance"
			+ " est divisée par %d. Le banc plonge ensuite quelque temps."
		) % [
			_balance.net_food, roundi(_balance.net_good_min), roundi(_balance.net_good_max),
			roundi(1.0 / _balance.net_bad_distance),
		],
		FishingSystem.cast_order([ship.id])
	)
	action.refusal = FishingSystem.cast_refusal(
		_balance, ship, shoal, FishingSystem.port_of(_view.ports, ship)
	)
	if ship.net_progress > 0.0:
		action.note = "à l'eau"
	elif shoal == null:
		action.note = "aucun banc"
	elif action.refusal.is_empty():
		action.note = "%d %%" % roundi(_balance.net_chance_from(ship, shoal) * 100.0)
	else:
		action.note = "attends"
	return action


## La chance est celle d'un lâcher à cet instant.
func _whaleboats_action(ship: Ship) -> BarAction:
	var whale: Whale = _view.whales.get(ship.hunt_target_id)
	var action := BarAction.create(
		WhalingSystem.LAUNCH, "Baleinières", WHALEBOAT_ICON,
		(
			"Touche H. Elles rament vers la baleine traquée et la harponnent. La bonne distance"
			+ " est entre %d et %d unités, entre les deux cercles : hors de là, la chance est"
			+ " divisée par %d. Votre niveau l'augmente, celui de la baleine la réduit."
		) % [
			roundi(_balance.harpoon_good_min), roundi(_balance.harpoon_good_max),
			roundi(1.0 / _balance.harpoon_bad_distance),
		],
		WhalingSystem.launch_order([ship.id])
	)
	action.refusal = WhalingSystem.launch_refusal(_balance, ship, whale)
	if whale == null:
		action.note = "aucune baleine"
	elif whale.hunter_id == ship.id:
		action.note = "en chasse"
	elif action.refusal.is_empty():
		action.note = "%d %%" % roundi(_balance.harpoon_chance(ship, whale) * 100.0)
	else:
		action.note = "attends"
	return action


func _cut_action(ship: Ship) -> BarAction:
	var action := BarAction.create(
		FlensingSystem.CUT, "Larguer", CUT_ICON,
		(
			"Le baleinier ne bouge pas tant qu'il dépèce sa baleine."
			+ " Couper les amarres le libère : il garde ce qui est à bord et perd le reste."
		),
		FlensingSystem.cut_order([ship.id])
	)
	action.note = "encore %d s" % ceili(ship.flensing.time - ship.flensing.elapsed)
	return action


func _describe_boats(ship: Ship) -> PackedStringArray:
	var lines: PackedStringArray = [
		"Baleinières %d/%d" % [ship.ready_boats(_balance), _balance.whaleboats]
	]
	if ship.boats_out > 0:
		lines.append("à l'abordage")
	if not ship.boats_adrift.is_empty():
		lines.append("une repêchée dans %d s" % ceili(ship.boats_adrift.min()))
	if ship.broken_boats > 0:
		lines.append("%d à réparer : charge %d bois dans un port" % [
			ship.broken_boats, ship.broken_boats * _balance.whaleboat_repair_wood
		])
	return lines


## Le prix est celui d'une remise à neuf, mais il se paie au fur et à mesure.
func _repair_action(ship: Ship) -> BarAction:
	var action := BarAction.create(
		RepairSystem.REPAIR, "Réparer", REPAIR_ICON,
		"Le navire rejoint votre port le plus proche et s'y répare. Vous payez au fur et à mesure.",
		RepairSystem.repair_order([ship.id])
	)
	if not RepairSystem.is_damaged(_balance, ship):
		action.note = "coque intacte"
		action.refusal = "Rien à réparer"
	elif ship.is_repair_ordered:
		action.note = "en cours" if ship.is_repairing else "en route"
		action.refusal = "Donnez-lui un autre ordre pour arrêter"
	else:
		var port: Port = _view.nearest_own_port(ship.position)
		action.ask_price(_balance.repair_price(ship), _view, port)
		if port == null:
			action.refusal = "Il faut un port pour réparer"
		elif action.price.is_empty():
			action.note = "déjà payé"
		elif Cost.missing(port, _balance.repair_cost).is_empty():
			# De quoi commencer suffit.
			action.refusal = ""
	return action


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
	var kind: String = ShipClass.name_of(ship)
	if ship.is_flagship:
		kind = "Radeau" if ship.is_raft else "%s amiral%s" % [
			kind, "e" if ship.type == ShipType.FRIGATE else ""
		]
	if ship.is_fishing_boat():
		return kind
	var thresholds: Array[int] = _balance.level_experience_of(ship)
	if ship.level > thresholds.size():
		return "%s  ·  Niveau %d (maximum)" % [kind, ship.level]
	return "%s  ·  Niveau %d  ·  expérience %d/%d" % [
		kind, ship.level, ship.experience, thresholds[ship.level - 1]
	]


func _describe_modules(ship: Ship) -> String:
	if ship.is_raft:
		return "Ses modules l'attendent à son épave" if _view.wrecks.has(ship.owner_id) else "Sans modules"
	if ship.is_fishing_boat():
		return "Hors de la limite de flotte"
	var parts: Array = ship.modules.map(func(module: int) -> String: return ShipModule.NAMES[module])
	if _module_choice.visible:
		parts.append("choisissez un module")
	elif parts.is_empty():
		parts.append("Aucun module")
	if not ship.upgrades.is_empty():
		parts.append(ShipUpgradeChoice.describe_all(ship))
	var choices: int = ShipUpgrade.open_count(ship)
	if choices > 0:
		parts.append("choisissez %d amélioration%s" % [choices, "s" if choices > 1 else ""])
	if ship.ship_class == ShipClass.SMALL:
		var missing: int = ShipClassSystem.missing_experience(_balance, ship)
		parts.append("choisissez sa classe" if missing == 0 else "gros navire dans %d point%s d'expérience" % [
			missing, "s" if missing > 1 else ""
		])
	return "  ·  ".join(parts)
