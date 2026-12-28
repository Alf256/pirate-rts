class_name BuildingActions
extends RefCounted
## Ce que l'on peut faire d'un bâtiment debout : l'améliorer, le réparer, arrêter ou relancer
## un atelier, allumer ou éteindre un phare. Dit aussi ce qu'il fait à chaque niveau.

const SWITCH: StringName = &"switch_refining"
const SWITCH_LIGHT: StringName = &"switch_light"
## Un bouton par portée de canon et par sorte de boulet.
const FORGES: Dictionary[int, StringName] = {
	GunType.SHORT: &"forge_short_guns",
	GunType.LONG: &"forge_long_guns",
	Ammo.ROUND_SHOT: &"forge_round_shot",
	Ammo.CHAIN_SHOT: &"forge_chain_shot",
}
const FORGE_ICONS: Dictionary[int, Texture2D] = {
	GunType.SHORT: preload("res://assets/hud/modules/short_gun.svg"),
	GunType.LONG: preload("res://assets/hud/modules/long_guns.svg"),
	Ammo.ROUND_SHOT: preload("res://assets/hud/modules/round_shot.svg"),
	Ammo.CHAIN_SHOT: preload("res://assets/hud/modules/chain_shot.svg"),
}
## Un bouton par bâtiment à améliorer.
const UPGRADES: Dictionary[int, StringName] = {
	Building.WAREHOUSE: &"upgrade_warehouse",
	Building.SHIPYARD: &"upgrade_shipyard",
	Building.TOWER: &"upgrade_tower",
	Building.DISTILLERY: &"upgrade_distillery",
	Building.CLOTH_WORKSHOP: &"upgrade_cloth_workshop",
	Building.POWDER_MILL: &"upgrade_powder_mill",
	Building.FUR_HOUSE: &"upgrade_fur_house",
	Building.MISSION: &"upgrade_mission",
	Building.TAVERN: &"upgrade_tavern",
	Building.FORT: &"upgrade_fort",
	Building.TRADING_POST: &"upgrade_trading_post",
	Building.ROYAL_ARSENAL: &"upgrade_royal_arsenal",
	Building.MINT: &"upgrade_mint",
	Building.WRECKERS_LIGHT: &"upgrade_wreckers_light",
	Building.LIGHTHOUSE: &"upgrade_lighthouse",
	Building.SMUGGLERS_POST: &"upgrade_smugglers_post",
}
## Un bouton par bâtiment abîmé, à côté de son amélioration.
const REPAIRS: Dictionary[int, StringName] = {
	Building.WAREHOUSE: &"repair_warehouse",
	Building.SHIPYARD: &"repair_shipyard",
	Building.TOWER: &"repair_tower",
	Building.DISTILLERY: &"repair_distillery",
	Building.CLOTH_WORKSHOP: &"repair_cloth_workshop",
	Building.POWDER_MILL: &"repair_powder_mill",
	Building.FUR_HOUSE: &"repair_fur_house",
	Building.MISSION: &"repair_mission",
	Building.TAVERN: &"repair_tavern",
	Building.FORT: &"repair_fort",
	Building.TRADING_POST: &"repair_trading_post",
	Building.ROYAL_ARSENAL: &"repair_royal_arsenal",
	Building.MINT: &"repair_mint",
	Building.WRECKERS_LIGHT: &"repair_wreckers_light",
	Building.LIGHTHOUSE: &"repair_lighthouse",
	Building.SMUGGLERS_POST: &"repair_smugglers_post",
	Building.SAWMILL: &"repair_sawmill",
	Building.FISHING_HUT: &"repair_fishing_hut",
}
## Noms trop longs pour un bouton : son infobulle les donne en entier.
const SHORT_NAMES: Dictionary[int, String] = {
	Building.FUR_HOUSE: "Fourrures",
	Building.TRADING_POST: "Comptoir",
	Building.SMUGGLERS_POST: "Comptoir",
	Building.ROYAL_ARSENAL: "Arsenal",
	Building.MINT: "Monnaies",
	Building.WRECKERS_LIGHT: "Phare",
	Building.FISHING_HUT: "Pêcheur",
}


## Assez court pour un bouton.
static func title(building: int, faction: int) -> String:
	if building == Building.FISHING_HUT and faction == Faction.ISLANDER:
		return "Pêcheurs"
	return SHORT_NAMES.get(building, Building.NAMES[building])


## Améliorer le bâtiment de ce rang.
static func upgrade_of(view: PlayerView, port: Port, index: int) -> BarAction:
	return upgrade(
		view, port, port.buildings[index], port.building_places[index], port.building_levels[index]
	)


## `Building.NONE` : le port lui-même.
static func upgrade(
	view: PlayerView, port: Port, building: int, place: Vector2, level: int
) -> BarAction:
	var balance: Balance = view.balance()
	var is_port: bool = building == Building.NONE
	var faction: int = view.players[port.owner_id].faction
	var name: String = "Port" if is_port else title(building, faction)
	var action := BarAction.create(
		PortActions.UPGRADE_PORT if is_port else UPGRADES[building],
		name,
		Portraits.PORTS[faction] if is_port else Portraits.building(building, faction),
		"",
		UpgradeSystem.port_order(port.id) if is_port
			else UpgradeSystem.building_order(port.id, place)
	)
	if level >= Balance.MAX_LEVEL:
		action.effect = describe_level(view, building, level)
		action.level = level
		action.note = "maximum"
		action.refusal = "Niveau maximum"
		return action
	action.level = level + 1
	action.effect = "%s\nAujourd'hui : %s\nTravaux : %s" % [
		describe_level(view, building, level + 1),
		describe_level(view, building, level).to_lower(),
		Countdown.text(
			balance.work_time_of(port, balance.upgrade_time[level - 1])
		),
	]
	if WorksiteSystem.is_under_way(view.worksites_of(port.id), place):
		action.note = "en travaux"
		action.refusal = PortActions.UNDER_WAY
		return action
	action.ask_price(
		balance.upgrade_price(building, level, view.players[view.player_id].faction), view, port
	)
	return action


## Effet d'un bâtiment, ou du port, à ce niveau.
static func describe_level(view: PlayerView, building: int, level: int) -> String:
	var balance: Balance = view.balance()
	if Building.PRODUCTS.has(building):
		return _describe_refining(view, building, level)
	if Building.UNIQUE.has(building):
		return _describe_unique(view, building, level)
	match building:
		Building.WAREHOUSE:
			return "%d places de plus pour chaque ressource" % balance.warehouse_stockpile[level - 1]
		Building.SHIPYARD:
			return "Un navire en %s" % Countdown.text(
				balance.ship_build_time_at(view.player_id, level)
			)
		Building.TOWER:
			var cannons: int = balance.tower_cannons[level - 1]
			return "%d canon%s de plus" % [cannons, "s" if cannons > 1 else ""]
		Building.TRADING_POST:
			return "La métropole paie chaque commande %d or de plus que ses cargaisons" % (
				balance.trading_post_profit[level - 1]
			)
		Building.LIGHTHOUSE:
			return describe_light(balance, level)
		Building.SMUGGLERS_POST:
			if not Building.is_unlocked(balance, view.player_id, building):
				return "Sans effet : il faut la compétence « Comptoir pirate »"
			return "Un contrebandier paie %d or et %d points par cargaison volée" % [
				balance.smugglers_gold[level - 1], balance.smuggled_points,
			]
		Building.FORT, Building.TAVERN:
			return BarracksActions.describe(balance, building, level, view.players[view.player_id].faction)
	return _describe_port(view, level)


## Avant sa petite tour, un port ne tire pas : sa description n'en parle pas.
static func _describe_port(view: PlayerView, level: int) -> String:
	var balance: Balance = view.balance()
	var text: String = "%d places par ressource, %d %s de chantier" % [
		balance.stockpile_limit(level) + balance.skill_bonus(view.player_id, &"stockpile"),
		balance.site_carts[level - 1] + balance.skill_bonus(view.player_id, &"site_carts"),
		Cart.title(view.players[view.player_id].faction, true),
	]
	if level < balance.port_gun_level or (
		view.players[view.player_id].faction == Faction.ISLANDER
	):
		return text
	return "%s, %stirs à %s dégâts" % [
		text, "une petite tour à canon, " if level == balance.port_gun_level else "",
		String.num(balance.port_cannon_damage_at(level)).trim_suffix(".0").replace(".", ","),
	]


static func _describe_refining(view: PlayerView, building: int, level: int) -> String:
	var balance: Balance = view.balance()
	var product: int = Building.PRODUCTS[building]
	return "%s → %s, en %s" % [
		Cost.text(balance.recipe(product, view.players[view.player_id].faction)),
		GoodsNames.counted(product, 1),
		Countdown.text(balance.refining_time_at(view.player_id, level)),
	]


static func _describe_unique(view: PlayerView, building: int, level: int) -> String:
	var balance: Balance = view.balance()
	match building:
		Building.FUR_HOUSE:
			return "%d points de plus pour chaque fourrure exportée" % (
				balance.fur_house_points[level - 1]
			)
		Building.MISSION:
			return "La mine d'or de ce port produit %d %% plus vite" % roundi(
				balance.mission_gold_speed[level - 1] * 100.0
			)
		Building.ROYAL_ARSENAL:
			var discount: int = balance.royal_arsenal_discount[level - 1]
			return (
				"Un navire proche peut y changer un module déjà posé"
				+ "\nTout module y coûte %d ressource%s de moins" % [
					discount, "s" if discount > 1 else ""
				]
			)
		Building.MINT:
			return "1 or remplace %d ressources manquantes dans n'importe quel prix" % (
				balance.mint_gold_worth[level - 1]
			)
	return "%s\nLes navires ennemis à moins de %d unités sont %d %% plus lents" % [
		describe_light(balance, level),
		roundi(balance.wreckers_light_range[level - 1]),
		roundi(balance.wreckers_light_slowdown * 100.0),
	]


static func describe_light(balance: Balance, level: int) -> String:
	return "Voit à %d unités ; la nuit, il brûle 1 huile de baleine et tous voient son feu" % roundi(
		balance.lighthouse_vision[level - 1]
	)


## Réparer le bâtiment de ce rang.
static func repair(view: PlayerView, port: Port, index: int) -> BarAction:
	var balance: Balance = view.balance()
	var building: int = port.buildings[index]
	var place: Vector2 = port.building_places[index]
	var lost: float = port.damage_of(index)
	var solidity: float = balance.building_solidity(port.owner_id, port.building_levels[index])
	var action := BarAction.create(
		REPAIRS[building],
		"Réparer",
		Portraits.building(building, view.players[port.owner_id].faction),
		"%s : solidité %d/%d\nTravaux : %s" % [
			Building.NAMES[building],
			ceili(solidity - lost), roundi(solidity),
			Countdown.text(lost / balance.building_repair_per_second),
		],
		BuildingRepairSystem.repair_order(port.id, place)
	)
	if WorksiteSystem.is_under_way(view.worksites_of(port.id), place):
		action.note = "en travaux"
		action.refusal = PortActions.UNDER_WAY
		return action
	action.ask_price(balance.building_repair_price(lost), view, port)
	return action


## Fabriquer un lot de ces canons ou de ces boulets dans le chantier naval de ce port.
static func forge(view: PlayerView, port: Port, item: int) -> BarAction:
	var balance: Balance = view.balance()
	var is_ammo: bool = item in Ammo.ALL
	var kind: int = item if is_ammo else GunType.range_of(item)
	var effect: String = (
		"Un lot de %d\n%s" % [balance.ammo_batch, AmmoChoice.describe(balance, item)] if is_ammo
		else _describe_gun(balance, item)
	)
	var action := BarAction.create(
		FORGES[kind], GunsmithSystem.short_name(item), FORGE_ICONS[kind],
		"%s\nÀ embarquer sur un navire près de ce port\nTravaux : %s" % [
			effect, Countdown.text(balance.gun_batch_time)
		],
		GunsmithSystem.forge_order(port.id, item)
	)
	action.ask_price(GunsmithSystem.batch_cost(balance, item), view, port)
	var refusal: String = GunsmithSystem.forge_refusal(
		balance, port, item, view.players[view.player_id].faction
	)
	action.refusal = action.refusal if refusal.is_empty() else refusal
	return action


static func _describe_gun(balance: Balance, gun: int) -> String:
	var stats: GunStats = balance.stats_of_gun(gun)
	return "Un lot de %d : %s, %s, bonne distance de %d à %d%s" % [
		balance.gun_batch, GunType.NAMES[gun],
		"longue portée" if GunType.range_of(gun) == GunType.LONG else "courte portée",
		roundi(stats.good_min), roundi(stats.good_max),
		"\nIl trouble l'équipage visé, qui tire et aborde moins bien"
			if balance.gun_shock.has(gun) else "",
	]


## Canons et boulets de ce port : ceux qu'il fabrique, puis ceux qu'il garde. Vide s'il n'en a
## pas.
static func describe_guns(balance: Balance, port: Port) -> String:
	var lines: PackedStringArray = []
	if not port.forge_queue.is_empty():
		var item: int = port.forge_queue[0]
		var line: String = "%d × %s dans %s" % [
			GunsmithSystem.batch_size(balance, item), GunsmithSystem.short_name(item),
			Countdown.text(port.forge_time_left)
		]
		if port.forge_queue.size() > 1:
			line += ", %d lots au total" % port.forge_queue.size()
		lines.append(line)
	var stored: PackedStringArray = []
	for item: int in port.armory:
		stored.append("%d × %s" % [port.armory[item], GunsmithSystem.short_name(item)])
	if not stored.is_empty():
		lines.append("En réserve : %s" % ", ".join(stored))
	return "\n".join(lines)


## Arrêter ou relancer l'atelier qui fabrique cette ressource.
static func switch(port: Port, product: int) -> BarAction:
	var is_paused: bool = product in port.paused_products
	return BarAction.create(
		SWITCH, "Relancer" if is_paused else "Arrêter", GoodsIcon.TEXTURES[product],
		"L'atelier reprend où il en était" if is_paused
			else "L'atelier s'arrête et vos ressources restent en stock",
		RefiningSystem.resume_order(port.id, product) if is_paused
			else RefiningSystem.pause_order(port.id, product)
	)


## Allumer ou éteindre le phare de ce port, qui en a un.
static func switch_light(view: PlayerView, port: Port) -> BarAction:
	var building: int = port.buildings[Lighthouse.index_in(port)]
	var is_off: bool = port.is_light_turned_off
	var action := BarAction.create(
		SWITCH_LIGHT, "Allumer" if is_off else "Éteindre",
		Portraits.building(building, view.players[port.owner_id].faction),
		"%s\n%s" % [Building.NAMES[building], (
			"Allumé, il voit au loin. La nuit, il brûle 1 huile de baleine et tous voient son feu"
			if is_off
			else "Éteint, il ne voit plus rien, ne brûle pas d'huile et personne ne voit son feu"
		)],
		LightSystem.turn_on_order(port.id) if is_off else LightSystem.turn_off_order(port.id)
	)
	if port.is_light_out:
		action.note = "éteint" if is_off else "sans huile"
	return action
