class_name SpecialtyChoice
extends Control
## Les trois feuilles du début de partie. Rien ne presse : « Plus tard » les range.

signal order_given(order: Order)
signal closed

@onready var _sheets: Array[Node] = $Desk/Board/Sheets.get_children()


func _ready() -> void:
	($Desk/Board/Later as Button).pressed.connect(closed.emit)
	visibility_changed.connect(_forget)
	for sheet: SpecialtySheet in _sheets:
		sheet.asked.connect(_forget)
		sheet.signed.connect(func(specialty: int) -> void:
			order_given.emit(SkillSystem.specialty_order(specialty))
		)


func _forget() -> void:
	for sheet: SpecialtySheet in _sheets:
		sheet.ask(false)
