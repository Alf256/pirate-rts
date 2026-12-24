class_name MatchMenu
extends CanvasLayer

signal leave_requested


func _ready() -> void:
	%LeaveButton.pressed.connect(leave_requested.emit)
