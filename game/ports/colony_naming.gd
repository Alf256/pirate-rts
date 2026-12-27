class_name ColonyNaming
extends PanelContainer
## Fenêtre qui propose de nommer une colonie : la première au début de la partie, puis chaque
## colonie fondée. Le joueur écrit un nom ou en tire un au hasard. La partie continue
## derrière ; fermer la fenêtre garde le nom que la colonie a déjà.

signal order_given(order: Order)

## Répond vrai tant qu'un autre écran occupe le joueur : la fenêtre attend son tour.
var is_waiting: Callable = func() -> bool: return false
## La première colonie ne se propose qu'une fois.
var is_proposed: bool = false

var _view: PlayerView
## Colonies fondées qui attendent la fenêtre, par leur place.
var _founded: Array[Vector2] = []
var _port_id: int = 0

@onready var _title: Label = %ColonyTitle
@onready var _name: LineEdit = %Name


func _ready() -> void:
	_name.max_length = Balance.new().port_name_max_length
	_name.text_submitted.connect(func(_text: String) -> void: _submit())
	(%Random as Button).pressed.connect(_draw_name)
	(%Submit as Button).pressed.connect(_submit)
	(%Close as Button).pressed.connect(close)


func show_event(event: MatchEvent) -> void:
	if event.type == FoundingSystem.FOUNDED:
		_founded.append(event.data["position"] as Vector2)


func show_view(view: PlayerView) -> void:
	_view = view
	if visible:
		if not _is_own(_port_id):
			close()
		return
	if is_waiting.call():
		return
	var ports: Array[Port] = view.own_ports()
	if not is_proposed and not ports.is_empty():
		is_proposed = true
		_open(ports[0], "Nommez votre colonie")
		_name.grab_focus()
		_name.select_all()
		return
	# Au milieu d'une partie, le clavier reste au joueur : il clique pour écrire.
	for port: Port in ports:
		if port.position in _founded:
			_founded.erase(port.position)
			_open(port, "Nommez votre nouvelle colonie")
			return


func close() -> void:
	_name.release_focus()
	hide()


func _open(port: Port, title: String) -> void:
	_port_id = port.id
	_title.text = title
	_name.text = port.port_name
	show()


## Un autre nom de son camp, que ne porte aucune colonie connue.
func _draw_name() -> void:
	var taken: Array[String] = [_name.text]
	for port: Port in _view.ports.values():
		taken.append(port.port_name)
	_name.text = PortNames.pick(_view.players[_view.player_id].faction, taken)


func _submit() -> void:
	# Un nom vide garde la fenêtre ouverte.
	if _name.text.strip_edges().is_empty():
		return
	if _name.text != _view.ports[_port_id].port_name:
		order_given.emit(NamingSystem.rename_port_order(_port_id, _name.text))
	close()


func _is_own(port_id: int) -> bool:
	return _view.ports.has(port_id) and _view.ports[port_id].owner_id == _view.player_id


func _input(event: InputEvent) -> void:
	if not visible:
		return
	var click := event as InputEventMouseButton
	if event.is_action_pressed(&"ui_cancel"):
		close()
		get_viewport().set_input_as_handled()
	elif click != null and click.pressed and not get_global_rect().has_point(click.position):
		# Un clic sur la carte rend le clavier au jeu, sans fermer la fenêtre.
		_name.release_focus()
