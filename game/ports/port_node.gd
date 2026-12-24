class_name PortNode
extends Node3D
## Port provisoire, aux couleurs de sa civilisation. Son propriétaire y lit le
## stock et le temps avant la prochaine cargaison.

var _max_stockpile: int = Balance.new().max_stockpile
var _goods := GoodsIcon.new(37.0, 11.0)

@onready var _roofs: Array[MeshInstance3D] = [$HouseRoof, $TowerRoof]
@onready var _flag: MeshInstance3D = $Flag
@onready var _crates: Array[Node] = $Crates.get_children()
@onready var _label: Label3D = $Label
@onready var _build_label: Label3D = $BuildLabel
@onready var _ring: Node3D = $SelectionRing


func _ready() -> void:
	_goods.hide()
	add_child(_goods)


func set_faction(faction: int) -> void:
	_goods.show_faction(faction)
	var roof_material := StandardMaterial3D.new()
	roof_material.albedo_color = FactionColors.HULL[faction]
	for roof: MeshInstance3D in _roofs:
		roof.material_override = roof_material
	var flag_material := StandardMaterial3D.new()
	flag_material.albedo_color = FactionColors.SAIL[faction]
	_flag.material_override = flag_material


func show_stockpile(port: Port) -> void:
	for index: int in _crates.size():
		(_crates[index] as Node3D).visible = index < port.stockpile
	var progress: String = "stock plein"
	if port.stockpile < _max_stockpile:
		progress = "prochaine %s" % Countdown.text(port.production_time_left)
	_label.text = "Cargaisons %d/%d\n%s" % [port.stockpile, _max_stockpile, progress]
	_label.visible = true
	_goods.show()


func show_construction(port: Port) -> void:
	_build_label.visible = port.is_building()
	_build_label.text = "Navire prêt dans %s" % Countdown.text(port.build_time_left)


func show_selected(is_selected: bool) -> void:
	_ring.visible = is_selected
