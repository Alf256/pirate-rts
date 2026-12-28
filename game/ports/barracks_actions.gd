class_name BarracksActions
extends RefCounted
## Ce que l'on fait là où un port recrute : recruter, armer et compléter les unités à portée,
## améliorer et réparer le bâtiment. Pour le menu du port, qui contient son Fort, et pour
## celui de la taverne (`BarracksMenu`).

const NOBODY: String = "Aucune unité près de ce bâtiment"


## `building` : Fort ou taverne, debout dans ce port du joueur, sauf dans un village. Là où ce camp ne recrute pas,
## un bouton dit quoi bâtir.
static func of(view: PlayerView, port: Port, building: int) -> Array[BarAction]:
	var index: int = port.buildings.find(building)
	var actions: Array[BarAction] = []
	if Barracks.is_village_of(view.balance(), view.player_id):
		# Un Fort pris à un autre camp ne change rien : le village recrute.
		actions = [_recruit_action(view, port), _special_action(view, port)]
	elif not recruits_in(view, building):
		actions.append(_elsewhere_action(view, port))
	else:
		var near: Array[Soldiers] = units_near(view, port)
		actions = [_recruit_action(view, port), _special_action(view, port)]
		for weapon: int in SoldiersWeapon.of_faction(view.players[view.player_id].faction):
			actions.append(_weapon_action(view, weapon, near))
		actions.append(_refill_action(view, near))
	if index < 0:
		return actions
	actions.append(BuildingActions.upgrade_of(view, port, index))
	if port.damage_of(index) > 0.0:
		actions.append(BuildingActions.repair(view, port, index))
	return actions


## Les ordres à envoyer pour ce bouton : une arme et des renforts valent pour toutes les
## unités à portée.
static func orders_for(view: PlayerView, port: Port, order: Order) -> Array[Order]:
	var orders: Array[Order] = []
	if order.type == LandCombatSystem.REFILL:
		for unit: Soldiers in SoldiersPanel.to_refill(units_near(view, port), view):
			orders.append(LandCombatSystem.refill_order(unit.id))
	elif order.type in WeaponSystem.ORDERS.values():
		var weapon: int = WeaponSystem.ORDERS.find_key(order.type)
		for unit: Soldiers in WeaponChoice.without(weapon, units_near(view, port)):
			orders.append(WeaponSystem.equip_order(unit.id, weapon))
	else:
		orders.append(order)
	return orders


static func recruits_in(view: PlayerView, building: int) -> bool:
	return building == Barracks.kind_for(view.balance(), view.player_id)


## Unités du joueur que ce port peut armer et compléter.
static func units_near(view: PlayerView, port: Port) -> Array[Soldiers]:
	var own: Array[Port] = [port]
	return view.soldiers.values().filter(func(unit: Soldiers) -> bool:
		return (
			unit.owner_id == view.player_id and not unit.is_aboard()
			and Barracks.port_near(view.balance(), unit, own) != null
		)
	)


static func count_text(near: Array[Soldiers]) -> String:
	return "%d unité%s à portée" % [near.size(), "s" if near.size() > 1 else ""]


## Fonction d'un Fort ou d'une taverne à ce niveau, pour ce camp.
static func describe(balance: Balance, building: int, level: int, faction: int) -> String:
	if building == Building.FORT:
		var cannons: int = balance.fort_cannons[level - 1]
		var defence: String = "%d canon%s de plus" % [cannons, "s" if cannons > 1 else ""]
		match faction:
			Faction.FRENCH:
				return "%s. Une recrue commence avec %d points d'expérience" % [
					defence, balance.fort_recruit_experience[level - 1]
				]
			Faction.SPANISH:
				return "%s. Les renforts arrivent %s fois plus vite" % [
					defence, String.num(balance.fort_refill_speed[level - 1], 1)
						.trim_suffix(".0").replace(".", ",")
				]
		return defence
	var most: int = balance.tavern_free_recruits[level - 1]
	return "Un abordage offre une recrue%s. Un navire réparé ici gagne %d points de chance à l'abordage" % [
		"" if most == 1 else ", %d d'avance au plus" % most,
		roundi(balance.tavern_boarding_chance[level - 1] * 100.0),
	]


static func _recruit_action(view: PlayerView, port: Port) -> BarAction:
	var balance: Balance = view.balance()
	var player: Player = view.players[view.player_id]
	var action := BarAction.create(
		SoldiersSystem.RECRUIT,
		"Guerrier" if player.faction == Faction.ISLANDER else Soldiers.NAMES[player.faction],
		Portraits.SOLDIERS[player.faction],
		_describe_warrior(balance) if player.faction == Faction.ISLANDER
		else "%d soldats, qui marchent et prennent la mer sur vos navires" % balance.soldiers_per_unit,
		SoldiersSystem.recruit_order(port.id)
	)
	var count: int = SoldiersSystem.count_of(view.soldiers, view.player_id)
	var most: int = balance.max_soldiers_of(view.player_id)
	if port.is_recruiting():
		_await_porters(action)
	elif count >= most:
		action.note = "%d/%d" % [count, most]
		action.refusal = SoldiersSystem.full_text(balance, view.player_id)
	elif Barracks.is_recruit_free(balance, player, port):
		action.note = "gratuit" if player.free_recruits == 1 else "%d gratuits" % player.free_recruits
	else:
		action.ask_price(Barracks.recruit_price(balance, player, port), view, port)
	return action


static func _describe_warrior(balance: Balance) -> String:
	return "%s.\n%s\nIl en faut %d pour prendre un port, en %s" % [
		WeaponChoice.USES[SoldiersWeapon.WAR_CLUB],
		WeaponChoice.describe(balance, SoldiersWeapon.WAR_CLUB), balance.warriors_to_capture,
		Countdown.text(balance.port_capture_time * balance.warriors_capture_slowdown),
	]


static func _describe_trainer(balance: Balance) -> String:
	return "%s.\nClic droit sur un port ennemi, à %d unités au plus. Chaque cargaison ramenée : +%d points et %s.\nIl emmène %d ouistitis libres de la troupe" % [
		WeaponChoice.USES[SoldiersWeapon.MARMOSETS], roundi(balance.theft_range),
		balance.theft_points, GoodsNames.counted(Goods.HAPPINESS, balance.theft_happiness),
		balance.marmosets_per_trainer,
	]


static func _special_action(view: PlayerView, port: Port) -> BarAction:
	var balance: Balance = view.balance()
	var weapon: int = SoldiersWeapon.special_of(view.players[view.player_id].faction)
	var action := BarAction.create(
		SoldiersSystem.RECRUIT_SPECIAL,
		"Dresseur" if weapon == SoldiersWeapon.MARMOSETS else Soldiers.SPECIAL_NAMES[weapon],
		Portraits.SPECIALISTS[weapon],
		_describe_trainer(balance) if weapon == SoldiersWeapon.MARMOSETS else "%d hommes. %s.\n%s" % [
			balance.special_unit_sizes[weapon], WeaponChoice.USES[weapon],
			WeaponChoice.describe(balance, weapon),
		],
		SoldiersSystem.recruit_special_order(port.id)
	)
	var count: int = SoldiersSystem.count_of(view.soldiers, view.player_id)
	var most: int = balance.max_soldiers_of(view.player_id)
	if not Barracks.trains_special(balance, port):
		var level: int = balance.special_unit_level_of(view.player_id)
		action.note = "niveau %d" % level
		action.refusal = "Améliorez ce bâtiment au niveau %d" % level
	elif port.is_recruiting():
		_await_porters(action)
	elif count >= most:
		action.note = "%d/%d" % [count, most]
		action.refusal = SoldiersSystem.full_text(balance, view.player_id)
	else:
		action.ask_price(
			Barracks.special_price(balance, view.players[view.player_id], port), view, port
		)
		if action.refusal.is_empty() and weapon == SoldiersWeapon.MARMOSETS:
			action.refusal = view.players[view.player_id].troop.lack(
				view.farm_carts, view.player_id, balance.marmosets_per_trainer
			)
	return action


static func _await_porters(action: BarAction) -> void:
	action.note = "en route"
	action.refusal = SoldiersSystem.RECRUITING


static func _weapon_action(view: PlayerView, weapon: int, near: Array[Soldiers]) -> BarAction:
	var taking: Array[Soldiers] = WeaponChoice.without(weapon, near)
	var action: BarAction = WeaponChoice.action_for(weapon, taking, view)
	if near.is_empty():
		action.refusal = NOBODY
	elif near.all(func(unit: Soldiers) -> bool: return SoldiersWeapon.is_special(unit.weapon)):
		action.note = ""
		action.refusal = "Une unité spéciale garde son arme"
	elif taking.is_empty():
		action.note = "équipé"
		action.refusal = "Vos unités à portée la portent déjà"
	return action


static func _refill_action(view: PlayerView, near: Array[Soldiers]) -> BarAction:
	var action: BarAction = SoldiersPanel.refill_action(near, view)
	if near.is_empty():
		action.note = ""
		action.refusal = NOBODY
	return action


## Ce camp recrute ailleurs dans ce port, ou doit d'abord bâtir de quoi le faire.
static func _elsewhere_action(view: PlayerView, port: Port) -> BarAction:
	var action: BarAction = _recruit_action(view, port)
	action.note = "ailleurs"
	action.refusal = (
		"Vos soldats se recrutent dans l'autre bâtiment : %s"
		% Building.NAMES[Barracks.kind_for(view.balance(), view.player_id)].to_lower()
		if Barracks.is_in(view.balance(), port)
		else Barracks.advice(view.balance(), view.player_id)
	)
	return action
