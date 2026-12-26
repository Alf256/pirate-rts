class_name DriftwoodSystem
extends GameSystem
## Un joueur sans scierie ni de quoi en bâtir une ramasse du bois flotté, juste assez pour
## la prochaine. Sinon, une scierie détruite le laisserait sans bois pour toujours.


func tick(state: Match, delta: float) -> void:
	for player: Player in state.players.values():
		var ports: Array[Port] = state.ports_of(player.id)
		if not _is_stuck(state, ports):
			player.driftwood_search = 0.0
			continue
		player.driftwood_search += delta
		if player.driftwood_search >= state.balance.driftwood_time:
			player.driftwood_search = 0.0
			ports[0].add_goods(Goods.WOOD)


func _is_stuck(state: Match, ports: Array[Port]) -> bool:
	if ports.is_empty() or Sawmill.kept_wood(state.balance, ports) == 0:
		return false
	return Cost.available(ports, Goods.WOOD) < state.balance.sawmill_cost.get(Goods.WOOD, 0)
