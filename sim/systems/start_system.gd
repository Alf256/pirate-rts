class_name StartSystem
extends GameSystem
## Donne à chaque joueur son navire de départ, avec un explorateur à bord, et son
## port. Celui d'un marchand a déjà du stock. Une partie d'essai remplit tout.


func setup(state: Match, config: MatchConfig) -> void:
	for index: int in config.factions.size():
		var player: Player = state.add_player(index + 1, config.factions[index])
		var ship: Ship = state.add_ship(player.id, config.start_positions[index])
		ship.has_explorer = true
		ship.is_flagship = true
	for index: int in config.factions.size():
		var port: Port = state.add_port(index + 1, config.start_ports[index])
		if state.balance.starting_clearing > 0.0:
			WoodcuttingSystem.fell(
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
