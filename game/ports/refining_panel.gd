class_name RefiningPanel
extends VBoxContainer
## Ce que fabriquent les bâtiments du port sélectionné, une ligne par ressource.

signal order_given(order: Order)

const ROW_SCENE: PackedScene = preload("res://game/ports/refining_row.tscn")

var _port: Port


func show_port(port: Port, balance: Balance, faction: int) -> void:
	_port = port
	var products: Array[int] = port.products()
	while get_child_count() < products.size():
		var added: RefiningRow = ROW_SCENE.instantiate()
		added.pressed.connect(_toggle.bind(added))
		add_child(added)
	for index: int in get_child_count():
		var row: RefiningRow = get_child(index)
		row.visible = index < products.size()
		if row.visible:
			row.show_product(products[index], port, balance, faction)


func _toggle(row: RefiningRow) -> void:
	order_given.emit(
		RefiningSystem.resume_order(_port.id, row.product)
		if row.product in _port.paused_products
		else RefiningSystem.pause_order(_port.id, row.product)
	)
