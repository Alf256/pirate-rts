class_name Barracks
extends RefCounted
## La caserne : le bâtiment où l'on recrute, arme et complète les soldats. Chaque camp a
## la sienne, avec une petite fonction que garde celui qui la prend.
## Hôtel des mousquetaires : une recrue a déjà de l'expérience. Presidio : les renforts
## arrivent plus vite. Taverne : un abordage offre une recrue, et les équipages s'y reposent
## (`UniqueBuilding.rest_crew`).


## Rang de la caserne de ce port, ou -1.
static func index_in(port: Port) -> int:
	for index: int in port.buildings.size():
		if Building.is_barracks(port.buildings[index]):
			return index
	return -1


static func is_in(port: Port) -> bool:
	return index_in(port) >= 0


## Place de la caserne de ce port, qui doit en avoir une.
static func place_of(port: Port) -> Vector2:
	return port.building_places[index_in(port)]


## Un de ces ports dont la caserne est à portée de ces soldats, ou null.
static func port_near(balance: Balance, soldiers: Soldiers, ports: Array[Port]) -> Port:
	for port: Port in ports:
		if is_in(port) and (
			place_of(port).distance_to(soldiers.position) <= balance.soldiers_refill_range
		):
			return port
	return null


## Prix d'une recrue dans cette caserne. Vide si un abordage l'a déjà gagnée.
static func recruit_price(balance: Balance, player: Player, port: Port) -> Dictionary[int, int]:
	if is_recruit_free(player, port):
		return {}
	return Cost.for_faction(balance.soldiers_cost, player.faction)


## Vrai si cette caserne recrute aussi l'unité spéciale du camp de son propriétaire.
static func trains_special(balance: Balance, port: Port) -> bool:
	return is_in(port) and port.building_levels[index_in(port)] >= (
		balance.special_unit_level_of(port.owner_id)
	)


static func is_recruit_free(player: Player, port: Port) -> bool:
	return player.free_recruits > 0 and port.has_building(Building.TAVERN)


static func recruit_experience(balance: Balance, port: Port) -> int:
	var level: int = port.building_level(Building.MUSKETEERS_HALL)
	var experience: int = balance.musketeers_hall_experience[level - 1] if level > 0 else 0
	var extra_levels: int = balance.skill_bonus(port.owner_id, &"recruit_level")
	if extra_levels > 0:
		experience = maxi(experience, balance.soldiers_level_experience[extra_levels - 1])
	return experience


## Secondes pour chaque soldat qui complète une unité.
static func refill_time(balance: Balance, port: Port) -> float:
	var level: int = port.building_level(Building.PRESIDIO)
	return balance.soldiers_refill_time / (
		(balance.presidio_refill_speed[level - 1] if level > 0 else 1.0)
		* balance.skill_factor(port.owner_id, &"refill_speed")
	)


## Après un abordage. La meilleure taverne du joueur fixe combien de recrues il garde.
static func reward_boarding(state: Match, player_id: int) -> void:
	var most: int = 0
	for port: Port in state.ports_of(player_id):
		var level: int = port.building_level(Building.TAVERN)
		if level > 0:
			most = maxi(most, state.balance.tavern_free_recruits[level - 1])
	var player: Player = state.players[player_id]
	player.free_recruits = maxi(player.free_recruits, mini(player.free_recruits + 1, most))
