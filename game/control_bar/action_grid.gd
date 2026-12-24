class_name ActionGrid
extends GridContainer
## Un bouton par action possible, quel que soit leur nombre.

signal order_given(order: Order)

const BUTTON_SCENE: PackedScene = preload("res://game/control_bar/action_button.tscn")


func show_actions(actions: Array[BarAction]) -> void:
	while get_child_count() < actions.size():
		var button: ActionButton = BUTTON_SCENE.instantiate()
		add_child(button)
		button.chosen.connect(order_given.emit)
	for index: int in get_child_count():
		var button: ActionButton = get_child(index)
		button.visible = index < actions.size()
		if button.visible:
			button.show_action(actions[index])


func button_for(key: StringName) -> ActionButton:
	for button: ActionButton in get_children():
		if button.visible and button.key() == key:
			return button
	return null
