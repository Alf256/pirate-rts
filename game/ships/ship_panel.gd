class_name ShipPanel
extends MarginContainer
## Navires sélectionnés : un seul, en trois onglets (caractéristiques, cale, armes), ou une fiche
## pour chacun. L'onglet choisi reste ouvert d'un navire à l'autre.

signal order_given(order: Order)

## Dans l'ordre des boutons et des pages.
enum Tab { STATS, HOLD, ARMS }

const CARD_SCENE: PackedScene = preload("res://game/ships/ship_card.tscn")
const CARDS_PER_LINE: int = 5
const REPAIR_ICON: Texture2D = preload("res://assets/hud/ship.png")
const NET_ICON: Texture2D = preload("res://assets/hud/net.svg")
const WHALEBOAT_ICON: Texture2D = preload("res://assets/hud/whaleboat.svg")
const CUT_ICON: Texture2D = preload("res://assets/hud/whale_oil.svg")
const RAFT_ICON: Texture2D = preload("res://assets/hud/raft.svg")
## Écart compris.
const CARD_WIDTH: float = 104.0
const STATS_TITLE: String = "Caractéristiques"

var _balance := Balance.new()
var _view: PlayerView
var _selected: Array[int] = []
var _tab: Tab = Tab.STATS
var _is_squeezed: bool = false

@onready var _single: VBoxContainer = %Single
@onready var _tabs: Array[Node] = %Tabs.get_children()
@onready var _pages: Array[Node] = %Pages.get_children()
@onready var _portrait: TextureRect = %Portrait
@onready var _name_editor: ShipNameEditor = %ShipNameEditor
@onready var _flagship: TextureRect = %Flagship
@onready var _level: Label = %Level
@onready var _hull: ProgressBar = %Hull
@onready var _hull_text: Label = %HullText
@onready var _traits: Label = %Traits
@onready var _state: Label = %State
@onready var _room: Label = %Room
@onready var _hold: GoodsCounts = %Hold
@onready var _hold_text: Label = %HoldText
@onready var _modules: Label = %Modules
@onready var _module_choice: ModuleChoice = %ModuleChoice
@onready var _class_choice: ShipClassChoice = %ShipClassChoice
@onready var _upgrade_choice: ShipUpgradeChoice = %ShipUpgradeChoice
@onready var _gun_rack: GunRack = %GunRack
@onready var _magazine_rack: MagazineRack = %MagazineRack
@onready var _guns_text: Label = %GunsText
@onready var _shots_text: Label = %ShotsText
@onready var _yard_text: Label = %YardText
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
	for tab: int in _tabs.size():
		(_tabs[tab] as Button).pressed.connect(show_tab.bind(tab))
	show_tab(_tab)


func show_tab(tab: Tab) -> void:
	_tab = tab
	_open_page(tab)


func _open_page(tab: Tab) -> void:
	for index: int in _tabs.size():
		(_tabs[index] as Button).set_pressed_no_signal(index == tab)
		(_pages[index] as Control).visible = index == tab
	# Les canons prennent toute la largeur.
	_portrait.visible = tab != Tab.ARMS


func set_selected(ship_ids: Array[int]) -> void:
	_selected = ship_ids
	_name_editor.set_selected(ship_ids)
	_refresh()


## Vrai : la place manque, un navire seul n'a que sa fiche.
func set_squeezed(is_squeezed: bool) -> void:
	if is_squeezed != _is_squeezed:
		_is_squeezed = is_squeezed
		_refresh()


func show_view(view: PlayerView) -> void:
	_view = view
	_balance = view.balance()
	_name_editor.show_view(view)
	_refresh()


func _refresh() -> void:
	var ships: Array[Ship] = []
	for ship_id: int in _selected:
		var ship: Ship = null if _view == null else _view.ships.get(ship_id)
		# Le navire d'un adversaire n'a pas de fiche : sa soute et son expérience sont secrètes.
		if ship != null and ship.owner_id == _view.player_id:
			ships.append(ship)
	visible = not ships.is_empty()
	_single.visible = ships.size() == 1 and not _is_squeezed
	_cards.visible = visible and not _single.visible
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
	# Une barque de pêche n'a ni cale ni canon : une seule page suffit.
	(%Tabs as Control).visible = not ship.is_fishing_boat()
	# Une pirogue n'a pas de canon : pas d'onglet d'armes.
	(_tabs[Tab.ARMS] as Control).visible = not ship.is_pirogue()
	_open_page(
		Tab.STATS if ship.is_fishing_boat() or (ship.is_pirogue() and _tab == Tab.ARMS) else _tab
	)
	_show_stats(ship)
	_show_hold(ship)
	_show_arms(ship)


func _show_stats(ship: Ship) -> void:
	_traits.text = _describe_traits(ship)
	_repair.show_action(_rebuild_action(ship) if ship.is_raft else _repair_action(ship))
	_module_choice.show_ship(ship, _view)
	_class_choice.show_ship(ship, _view)
	_upgrade_choice.show_ship(ship, _balance)
	# La barre reste étroite : l'amélioration, gratuite, se choisit avant le module.
	if _upgrade_choice.visible:
		_module_choice.hide()
	_modules.text = _describe_modules(ship)
	var is_waiting: bool = [_upgrade_choice, _module_choice, _class_choice].any(_can_choose)
	(_tabs[Tab.STATS] as Button).text = STATS_TITLE + (" !" if is_waiting else "")
	# Avec quatre classes à choisir, la barre passerait sous la boussole.
	_repair.visible = (
		ship.is_raft or RepairSystem.is_damaged(_balance, ship)
		or not (_class_choice.visible or _upgrade_choice.visible)
	)
	var lines: PackedStringArray = _describe_state(ship)
	_whaleboats.visible = ship.ship_class == ShipClass.WHALER and not ship.is_raft
	if _whaleboats.visible:
		_whaleboats.show_action(
			_whaleboats_action(ship) if ship.flensing == null else _cut_action(ship)
		)
		lines.append_array(_describe_boats(ship))
	elif ship.is_fishing_boat():
		_whaleboats.show()
		_whaleboats.show_action(_net_action(ship))
	_state.text = "  ·  ".join(lines)
	_state.visible = not lines.is_empty()


## Vrai si un de ces boutons peut servir tout de suite.
func _can_choose(choice: Control) -> bool:
	return choice.visible and choice.get_children().any(
		func(button: ActionButton) -> bool: return button.visible and not button.disabled
	)


## Ce qui change un moment ce que vaut le navire.
func _describe_state(ship: Ship) -> PackedStringArray:
	var lines: PackedStringArray = []
	if ship.last_stand > 0.0:
		lines.append("Navire perdu : il tire encore %d s" % ceili(ship.last_stand))
	if ship.rigging_time_left > 0.0:
		lines.append("Gréement abîmé : %d %% plus lent" % roundi(ship.rigging_loss * 100.0))
	if _balance.skill_factor(ship.owner_id, &"line_reload") != 1.0 and (
		BattleLine.is_formed(_balance, _view.ships, ship)
	):
		lines.append("En ligne de bataille : tire plus vite")
	if _balance.skill_factor(ship.owner_id, &"convoy_speed") != 1.0 and (
		MerchantConvoy.is_formed(_balance, _view.ships, ship)
	):
		lines.append("En convoi : plus rapide")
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
	return lines


func _describe_traits(ship: Ship) -> String:
	if ship.is_raft:
		return "Intouchable, sans canons ni cale"
	if ship.is_fishing_boat():
		return _describe_colony(ship)
	var traits: String = "Vitesse %d  ·  Cale %d" % [
		roundi(_balance.ship_speed * _balance.factor_of(ship, &"speed")), _balance.holds_of(ship)
	]
	var most_guns: int = _balance.gun_limit_of(ship)
	return traits if most_guns == 0 else "%s  ·  Canons %d/%d" % [traits, ship.gun_count(), most_guns]


func _show_hold(ship: Ship) -> void:
	var holds: int = _balance.holds_of(ship)
	var free: int = holds - ship.used_holds(_balance)
	_room.text = "Un radeau n'a pas de cale" if ship.is_raft else (
		"Cale vide, %d place%s" % [holds, "s" if holds > 1 else ""] if ship.hold.is_empty()
		else "Cale pleine, %d/%d" % [holds, holds] if free <= 0
		else "Cale %d/%d, %d place%s libre%s" % [
			holds - free, holds, free, "s" if free > 1 else "", "s" if free > 1 else ""
		]
	)
	var aboard: Dictionary[int, String] = {}
	for goods: int in ship.hold:
		var count: int = ship.hold.count(goods)
		aboard[goods] = GoodsNames.NAMES[goods] + (" ×%d" % count if count > 1 else "")
	_hold.show_counts(aboard)
	_hold.visible = not aboard.is_empty()
	var lines: PackedStringArray = []
	if ship.has_explorer:
		lines.append("Explorateur à bord")
	var soldiers: Soldiers = _view.soldiers_aboard(ship.id)
	if soldiers != null:
		lines.append("%s à bord" % Soldiers.describe(
			soldiers.count, soldiers.faction, soldiers.weapon
		))
	_hold_text.text = "  ·  ".join(lines)
	_hold_text.visible = not lines.is_empty()


## Près d'un chantier naval, de quoi équiper le navire ; ailleurs, ce qu'il a à bord.
func _show_arms(ship: Ship) -> void:
	_gun_rack.show_ship(ship, _view)
	_magazine_rack.show_ship(ship, _view)
	var is_armable: bool = not ship.is_raft and _balance.gun_limit_of(ship) > 0
	_shots_text.visible = is_armable and not _magazine_rack.visible
	_yard_text.visible = is_armable and not _gun_rack.visible
	if not is_armable:
		_guns_text.text = (
			"Un radeau n'a pas de canons" if ship.is_raft
			else "Un baleinier ne porte aucun canon : ses baleinières abordent et harponnent"
		)
		return
	_guns_text.text = GunRack.describe(_balance, ship)
	if not ship.guns.is_empty() and not _gun_rack.visible:
		_guns_text.text += " : " + ", ".join(ship.guns.keys().map(
			func(gun: int) -> String: return "%d × %s" % [ship.guns[gun], GunType.NAMES[gun]]
		))
	_shots_text.text = "Soute à armement (%d de chaque au plus) : %s" % [
		_balance.magazine_of(ship), MagazineRack.describe(ship)
	]
	_yard_text.text = (
		"Aucun canon en réserve : fabriquez-en au chantier naval" if _magazine_rack.visible
		else "Pour l'équiper, amenez-le près d'un de vos ports qui a un chantier naval"
	)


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
			kind, "e" if ship.type in [ShipType.FRIGATE, ShipType.PIROGUE] else ""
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
	if ship.ship_class == ShipClass.SMALL and not ship.is_pirogue():
		var missing: int = ShipClassSystem.missing_experience(_balance, ship)
		parts.append("choisissez sa classe" if missing == 0 else "gros navire dans %d point%s d'expérience" % [
			missing, "s" if missing > 1 else ""
		])
	return "  ·  ".join(parts)
