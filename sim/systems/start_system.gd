class_name StartSystem
extends GameSystem
## Donne à chaque joueur son navire de départ, avec un explorateur à bord, et son
## port. Celui d'un marchand a déjà du stock. Une partie d'essai remplit tout et ajoute un
## navire de chaque classe que son camp sait mener.

## Places essayées sur chaque cercle autour du navire amiral, et nombre de cercles.
const PLACES: int = 12
const CIRCLES: int = 8


func setup(state: Match, config: MatchConfig) -> void:
	for index: int in config.factions.size():
		var player: Player = state.add_player(index + 1, config.factions[index])
		var ship: Ship = state.add_ship(player.id, config.start_positions[index])
		ship.has_explorer = true
		ship.is_flagship = true
	for index: int in config.factions.size():
		for ship_class: int in state.balance.starting_fleet_of(config.factions[index]):
			var place: Vector2 = _free_place(state, config.start_positions[index])
			state.add_ship(index + 1, place, 0.0, ship_class)
	for index: int in config.factions.size():
		var port: Port = state.add_port(index + 1, config.start_ports[index])
		if state.balance.starting_clearing > 0.0:
			Woodcutting.fell(
				state, state.map.forest().near(port.position, state.balance.starting_clearing),
				true
			)
		if Faction.is_merchant(config.factions[index]) and not port.harvestable.is_empty():
			port.stockpile[port.harvestable[0]] = state.balance.starting_stockpile
		port.stockpile[Goods.WOOD] = state.balance.starting_wood
		if state.balance.starting_reserve > 0:
			for goods: int in Goods.ALL:
				if Goods.can_obtain(config.factions[index], goods):
					port.stockpile[goods] = state.balance.starting_reserve


## La place la plus proche en mer, à l'écart des autres navires et d'un seul tenant avec
## le départ.
func _free_place(state: Match, start: Vector2) -> Vector2:
	var spacing: float = state.balance.starting_fleet_spacing
	for circle: int in range(1, CIRCLES + 1):
		for index: int in PLACES:
			var place: Vector2 = start + (
				Vector2.from_angle(TAU * index / PLACES) * spacing * circle
			)
			if state.navigation.is_clear(start, place) and state.ships.values().all(
				func(ship: Ship) -> bool: return ship.position.distance_to(place) >= spacing * 0.9
			):
				return place
	return start
