class_name MatchMenu
extends CanvasLayer

signal leave_requested


func _ready() -> void:
	%LeaveButton.pressed.connect(leave_requested.emit)


func show_view(view: PlayerView) -> void:
	var lines: PackedStringArray = []
	for player: Player in view.players.values():
		if player.is_absent:
			lines.append(
				"Joueur %d (%s) est absent" % [player.id, FactionNames.PLURAL[player.faction]]
			)
	%Absences.text = "\n".join(lines)
