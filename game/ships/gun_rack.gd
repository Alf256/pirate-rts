class_name GunRack
extends VBoxContainer
## Canons d'un navire près d'un chantier naval : une ligne par sorte, à bord ou gardée au
## port, avec de quoi en embarquer ou en débarquer. Maj + clic déplace tout ce qui tient.

signal order_given(order: Order)

const FONT_SIZE: int = 12
const BUTTON_SIZE: Vector2 = Vector2(22, 20)
const ALL_HINT: String = "Maj + clic : tout ce qui tient"

## Une ligne : son nom, ses deux boutons et ses comptes.
class Row:
	extends HBoxContainer
	var gun: int = GunType.NONE
	var title := Label.new()
	var unmount := Button.new()
	var aboard := Label.new()
	var mount := Button.new()
	var stored := Label.new()


	func _init() -> void:
		add_theme_constant_override(&"separation", 4)
		unmount.text = "−"
		mount.text = "+"
		title.custom_minimum_size.x = 112.0
		aboard.custom_minimum_size.x = 18.0
		aboard.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		for part: Control in [title, unmount, aboard, mount, stored]:
			part.add_theme_font_size_override(&"font_size", FONT_SIZE)
			add_child(part)


	## Dans l'arbre seulement : le style vient du thème de la barre.
	func _ready() -> void:
		for button: Button in [unmount, mount]:
			button.custom_minimum_size = BUTTON_SIZE
			button.focus_mode = Control.FOCUS_NONE
			for state: StringName in [&"normal", &"hover", &"pressed", &"disabled"]:
				var box: StyleBox = button.get_theme_stylebox(state).duplicate()
				box.set_content_margin_all(0.0)
				button.add_theme_stylebox_override(state, box)


var _ship_id: int = 0


func show_ship(ship: Ship, view: PlayerView) -> void:
	_ship_id = ship.id
	var balance: Balance = view.balance()
	var ports: Array[Port] = view.own_ports()
	var yard: Port = GunsmithSystem.yard_near(balance, ship, ports)
	var guns: Array[int] = []
	if yard != null and not ship.is_raft and balance.gun_limit_of(ship) > 0:
		guns = GunType.ALL.filter(func(gun: int) -> bool:
			return ship.guns.has(gun) or yard.guns_in_store(gun) > 0
		)
	visible = not guns.is_empty()
	while get_child_count() < guns.size():
		_add_row()
	for index: int in get_child_count():
		var row: Row = get_child(index)
		row.visible = index < guns.size()
		if not row.visible:
			continue
		var gun: int = guns[index]
		row.gun = gun
		row.title.text = GunType.NAMES[gun]
		row.aboard.text = str(ship.guns.get(gun, 0))
		row.stored.text = "au port : %d" % yard.guns_in_store(gun)
		_show_button(
			row.unmount, "Débarquer un canon", GunsmithSystem.unmount_refusal(balance, ship, ports, gun)
		)
		_show_button(
			row.mount, "Embarquer un canon. Chaque canon ralentit un peu le navire",
			GunsmithSystem.mount_refusal(balance, ship, ports, gun)
		)


## « 8/15 canons, 3 % moins rapide »
static func describe(balance: Balance, ship: Ship) -> String:
	var limit: int = balance.gun_limit_of(ship)
	if limit == 0:
		return "Ne porte pas de canon"
	if ship.guns.is_empty():
		return "Sans canon, %d au plus" % limit
	return "%d/%d canons, %d %% moins rapide" % [
		ship.gun_count(), limit, roundi(ship.gun_count() * balance.gun_weight * 100.0)
	]


func _show_button(button: Button, effect: String, refusal: String) -> void:
	button.disabled = not refusal.is_empty()
	button.tooltip_text = "%s\n%s" % [effect, ALL_HINT] if refusal.is_empty() else refusal


func _add_row() -> void:
	var row := Row.new()
	add_child(row)
	row.mount.pressed.connect(func() -> void:
		order_given.emit(GunsmithSystem.mount_order(_ship_id, row.gun, _is_all()))
	)
	row.unmount.pressed.connect(func() -> void:
		order_given.emit(GunsmithSystem.unmount_order(_ship_id, row.gun, _is_all()))
	)


func _is_all() -> bool:
	return Input.is_key_pressed(KEY_SHIFT)
