class_name VictoryScreen
extends CanvasLayer
## Fin de partie : le vainqueur, puis le classement.

signal leave_requested


func _ready() -> void:
	%HomeButton.pressed.connect(leave_requested.emit)


## Attend l'événement VictorySystem.MATCH_OVER.
func show_result(event: MatchEvent) -> void:
	var ranking: Array = event.data["ranking"]
	var best: int = ranking[0]["score"]
	var winners: Array[String] = []
	var won: bool = false
	var lines: Array[String] = []
	for line: Dictionary in ranking:
		var faction_name: String = FactionNames.PLURAL[line["faction"] as int]
		var is_own: bool = line["player_id"] == event.data["player_id"]
		if line["score"] == best:
			winners.append("les " + faction_name)
			won = won or is_own
		# Deux scores égaux partagent le même rang.
		var rank: int = 1
		for other: Dictionary in ranking:
			rank += int(other["score"] > line["score"])
		lines.append("%d.  %s%s  —  %d points" % [
			rank, faction_name, " (vous)" if is_own else "", line["score"]
		])
	if winners.size() > 1:
		%Title.text = "Égalité entre %s" % " et ".join(winners)
	elif won:
		%Title.text = "Victoire !"
	else:
		%Title.text = "L%s ont gagné" % winners[0].substr(1)
	%Ranking.text = "\n".join(lines)
