class_name ActionRing
extends Container
## Un bouton par action possible, en cercle, quel que soit leur nombre. Le premier est
## en haut, les suivants tournent comme une montre.

signal order_given(order: Order)

const BUTTON_SCENE: PackedScene = preload("res://game/control_bar/action_button.tscn")
## Du centre du cercle au centre des boutons, tant qu'ils y tiennent.
const RADIUS: float = 162.0
## Du centre d'un bouton à celui du suivant, au moins : même en diagonale, ils ne se
## chevauchent pas. Avec beaucoup de boutons, le cercle s'agrandit.
const SPACING: float = 108.0
## Largeur de la bande qui porte les boutons, plus fine qu'eux, et place qu'ils demandent.
const BAND: float = 26.0
const ROOM: float = 84.0
const BAND_COLOR: Color = Color(0.11, 0.07, 0.04, 0.6)
const EDGE_COLOR: Color = Color(0.78, 0.604, 0.294, 0.9)

var _radius: float = RADIUS


func show_actions(actions: Array[BarAction]) -> void:
	while get_child_count() < actions.size():
		var button: ActionButton = BUTTON_SCENE.instantiate()
		add_child(button)
		button.chosen.connect(order_given.emit)
		button.mouse_entered.connect(_raise.bind(button, true))
		button.mouse_exited.connect(_raise.bind(button, false))
	for index: int in get_child_count():
		var button: ActionButton = get_child(index)
		button.visible = index < actions.size()
		if button.visible:
			button.show_action(actions[index])
	var radius: float = RADIUS
	if actions.size() > 2:
		radius = maxf(RADIUS, SPACING / 2.0 / sin(PI / actions.size()))
	if radius != _radius:
		_radius = radius
		update_minimum_size()
		queue_sort()
		queue_redraw()


func button_for(key: StringName) -> ActionButton:
	for button: ActionButton in get_children():
		if button.visible and button.key() == key:
			return button
	return null


func _get_minimum_size() -> Vector2:
	return Vector2.ONE * (_radius * 2.0 + ROOM)


func _notification(what: int) -> void:
	if what == NOTIFICATION_SORT_CHILDREN:
		_arrange()


## Un clic entre deux boutons ne ferme pas le menu ; au centre, il vise le port.
func _has_point(point: Vector2) -> bool:
	return absf(point.distance_to(size / 2.0) - _radius) <= BAND / 2.0


func _draw() -> void:
	var center: Vector2 = size / 2.0
	draw_arc(center, _radius, 0.0, TAU, 128, BAND_COLOR, BAND, true)
	for side: float in [-0.5, 0.5]:
		draw_arc(center, _radius + BAND * side, 0.0, TAU, 128, EDGE_COLOR, 1.5, true)


func _arrange() -> void:
	var buttons: Array[Node] = get_children().filter(
		func(button: ActionButton) -> bool: return button.visible
	)
	for index: int in buttons.size():
		var button: ActionButton = buttons[index]
		var area: Vector2 = button.get_combined_minimum_size()
		var way: Vector2 = Vector2.UP.rotated(TAU * index / buttons.size())
		# Un conteneur rend sa taille normale à ce qu'il range.
		var grown: Vector2 = button.scale
		fit_child_in_rect(button, Rect2(size / 2.0 + way * _radius - area / 2.0, area))
		button.scale = grown


## Les boutons passent devant le texte du centre, et celui que l'on survole devant tous.
func _raise(button: ActionButton, is_raised: bool) -> void:
	z_index = 1 if is_raised else 0
	button.show_raised(is_raised)
