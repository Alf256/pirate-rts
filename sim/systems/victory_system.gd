class_name VictorySystem
extends GameSystem
## Termine la partie quand un joueur atteint le score fixé. Passe en dernier : si
## plusieurs l'atteignent au même pas, le score le plus élevé gagne, sinon égalité.

const MATCH_OVER: StringName = &"match_over"


func tick(state: Match, _delta: float) -> void:
	var ranking: Array[Player] = state.players.values()
	ranking.sort_custom(func(a: Player, b: Player) -> bool: return a.score > b.score)
	if ranking.is_empty() or ranking[0].score < state.target_score:
		return
	state.is_over = true
	var lines: Array[Dictionary] = []
	for player: Player in ranking:
		lines.append({"player_id": player.id, "faction": player.faction, "score": player.score})
	# Le résultat passe par un événement : contrairement à une vue, il arrive
	# toujours.
	for player_id: int in state.players:
		state.emit_event(
			MatchEvent.create(MATCH_OVER, {"player_id": player_id, "ranking": lines}), [player_id]
		)
