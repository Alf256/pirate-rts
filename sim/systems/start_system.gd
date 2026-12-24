class_name StartSystem
extends GameSystem
## Donne à chaque joueur son navire de départ, avec un explorateur à bord.


func setup(state: Match, config: MatchConfig) -> void:
	for index: int in config.factions.size():
		var player: Player = state.add_player(index + 1, config.factions[index])
		var ship: Ship = state.add_ship(player.id, config.start_positions[index])
		ship.has_explorer = true
