class_name HappinessSystem
extends GameSystem
## Le bonheur des Indigènes monte seul. Chaque exploitation au travail rallonge l'attente du
## prochain point, et un chantier l'arrête : elle reprend ensuite où elle en était.


func setup(state: Match, _config: MatchConfig) -> void:
	for player: Player in state.players.values():
		if player.faction == Faction.ISLANDER:
			player.happiness.points = state.balance.starting_happiness


func tick(state: Match, delta: float) -> void:
	for player: Player in state.players.values():
		if player.faction != Faction.ISLANDER or Happiness.is_halted(state.worksites, player.id):
			continue
		player.happiness.wait(delta, Happiness.wait_time(
			state.balance,
			Happiness.workplaces(state.balance, state.time, state.farm_carts, player.id)
		))
