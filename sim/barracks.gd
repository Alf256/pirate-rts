class_name Barracks
extends RefCounted
## La caserne d'un port : le bâtiment où son propriétaire recrute, arme et complète ses
## soldats. Le Fort pour les Français et les Espagnols, la taverne pour les pirates. Sa
## petite fonction est celle du camp de son propriétaire.
## Français : une recrue a déjà de l'expérience. Espagnols : les renforts arrivent plus vite.
## Pirates : un abordage offre une recrue, et les équipages se reposent à la taverne
## (`UniqueBuilding.rest_crew`).
## Indigènes : aucun bâtiment, tout village recrute devant ses huttes.

## Ce qu'il faut bâtir pour recruter.
const ADVICE: Dictionary[int, String] = {
	Building.FORT: "Bâtissez un Fort dans ce port pour y recruter",
	Building.TAVERN: "Bâtissez une taverne dans ce port pour y recruter",
	Building.NONE: "Votre peuple ne recrute pas de soldats",
}


## Le bâtiment où ce joueur recrute, ou `Building.NONE`.
static func kind_for(balance: Balance, player_id: int) -> int:
	return Building.BARRACKS.get(balance.factions[player_id], Building.NONE)


## Vrai si ce joueur recrute dans ses villages, sans rien bâtir.
static func is_village_of(balance: Balance, player_id: int) -> bool:
	return balance.factions[player_id] == Faction.ISLANDER


## Rang de la caserne de ce port, ou -1.
static func index_in(balance: Balance, port: Port) -> int:
	return port.buildings.find(kind_for(balance, port.owner_id))


static func is_in(balance: Balance, port: Port) -> bool:
	return is_village_of(balance, port.owner_id) or index_in(balance, port) >= 0


static func advice(balance: Balance, player_id: int) -> String:
	return ADVICE[kind_for(balance, player_id)]


## Place de la caserne de ce port, qui doit en avoir une.
static func place_of(balance: Balance, port: Port) -> Vector2:
	if is_village_of(balance, port.owner_id):
		return port.position
	return port.building_places[index_in(balance, port)]


## Autour de cette place, ce que la caserne occupe.
static func radius_of(balance: Balance, port: Port) -> float:
	if is_village_of(balance, port.owner_id):
		return balance.port_radius
	return balance.radius_of(kind_for(balance, port.owner_id))


## Prix entier d'une recrue de ce camp.
static func full_price(balance: Balance, faction: int) -> Dictionary[int, int]:
	if faction == Faction.ISLANDER:
		return balance.warrior_cost
	return Cost.for_faction(balance.soldiers_cost, faction)


## Un de ces ports dont la caserne est à portée de ces soldats, ou null.
static func port_near(balance: Balance, soldiers: Soldiers, ports: Array[Port]) -> Port:
	for port: Port in ports:
		if is_in(balance, port) and (
			place_of(balance, port).distance_to(soldiers.position) <= balance.soldiers_refill_range
		):
			return port
	return null


## Prix d'une recrue dans cette caserne. Vide si un abordage l'a déjà gagnée.
static func recruit_price(balance: Balance, player: Player, port: Port) -> Dictionary[int, int]:
	if is_recruit_free(balance, player, port):
		return {}
	return soldiers_price(balance, port, full_price(balance, player.faction))


static func special_price(balance: Balance, player: Player, port: Port) -> Dictionary[int, int]:
	return soldiers_price(
		balance, port, balance.special_unit_costs[SoldiersWeapon.special_of(player.faction)]
	)


## Ce prix d'une unité, moins les cargaisons que la boulangerie du port a fini d'épargner. Un
## prix est trop petit pour baisser de quelques centièmes : ils s'ajoutent d'un achat à l'autre.
static func soldiers_price(
	balance: Balance, port: Port, price: Dictionary[int, int]
) -> Dictionary[int, int]:
	@warning_ignore("integer_division")
	return Cost.reduced(price, _savings_after(balance, port, price) / 100)


## À appeler avant de payer ces soldats, avec leur prix entier.
static func save_on(balance: Balance, port: Port, price: Dictionary[int, int]) -> void:
	port.soldier_savings = _savings_after(balance, port, price) % 100


static func _savings_after(balance: Balance, port: Port, price: Dictionary[int, int]) -> int:
	return port.soldier_savings + (
		Cost.units(price) * balance.bakery_soldier_discount_at(port.bakery_level)
	)


## Vrai si cette caserne recrute aussi l'unité spéciale du camp de son propriétaire.
static func trains_special(balance: Balance, port: Port) -> bool:
	if is_village_of(balance, port.owner_id):
		return false
	return _level_in(balance, port) >= balance.special_unit_level_of(port.owner_id)


static func is_recruit_free(balance: Balance, player: Player, port: Port) -> bool:
	return player.free_recruits > 0 and is_in(balance, port)


static func recruit_experience(balance: Balance, port: Port) -> int:
	var level: int = _level_in(balance, port)
	var is_french: bool = balance.factions[port.owner_id] == Faction.FRENCH
	var experience: int = balance.fort_recruit_experience[level - 1] if is_french and level > 0 else 0
	var extra_levels: int = balance.skill_bonus(port.owner_id, &"recruit_level")
	if extra_levels > 0:
		experience = maxi(experience, balance.soldiers_level_experience[extra_levels - 1])
	return experience


## Secondes pour chaque soldat qui complète une unité.
static func refill_time(balance: Balance, port: Port) -> float:
	var level: int = _level_in(balance, port)
	var is_spanish: bool = balance.factions[port.owner_id] == Faction.SPANISH
	return balance.soldiers_refill_time / (
		(balance.fort_refill_speed[level - 1] if is_spanish and level > 0 else 1.0)
		* balance.skill_factor(port.owner_id, &"refill_speed")
	)


## Après un abordage. La meilleure taverne du pirate fixe combien de recrues il garde.
static func reward_boarding(state: Match, player_id: int) -> void:
	if kind_for(state.balance, player_id) != Building.TAVERN:
		return
	var most: int = 0
	for port: Port in state.ports_of(player_id):
		var level: int = _level_in(state.balance, port)
		if level > 0:
			most = maxi(most, state.balance.tavern_free_recruits[level - 1])
	var player: Player = state.players[player_id]
	player.free_recruits = maxi(player.free_recruits, mini(player.free_recruits + 1, most))


## 0 : ce port n'a pas de caserne pour son propriétaire.
static func _level_in(balance: Balance, port: Port) -> int:
	return port.building_level(kind_for(balance, port.owner_id))
