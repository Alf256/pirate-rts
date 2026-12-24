class_name PortNode
extends Node3D
## Port aux couleurs de sa civilisation. Son propriétaire y lit le
## stock et le temps avant la prochaine cargaison.

const CANNON_COLOR: Color = Color(1.0, 0.35, 0.25, 0.6)
const REPAIR_COLOR: Color = Color(0.55, 1.0, 0.55, 0.6)

var _balance := Balance.new()
var _goods := GoodsIcon.new(37.0, 11.0)

@onready var _body: Node3D = $Body
@onready var _crates: Array[Node] = $Body/Crates.get_children()
@onready var _label: Label3D = $Label
@onready var _level_label: Label3D = $LevelLabel
@onready var _build_label: Label3D = $BuildLabel
@onready var _ring: Node3D = $SelectionRing
@onready var _cannon_ring: RangeRing = $CannonRing
@onready var _repair_ring: RangeRing = $RepairRing


func _ready() -> void:
	_goods.hide()
	add_child(_goods)
	_cannon_ring.show_range(_balance.port_cannon_range, CANNON_COLOR)
	_repair_ring.show_range(_balance.port_repair_range, REPAIR_COLOR)


## Le danger d'un port ennemi se voit toujours ; les portées de ses propres
## ports, seulement quand ils sont sélectionnés.
func set_enemy(is_enemy: bool) -> void:
	_cannon_ring.visible = is_enemy


func set_faction(faction: int) -> void:
	_goods.show_faction(faction)
	_body.add_child(FactionModels.create(FactionModels.PORTS[faction]))


## Tourne le quai et son ponton vers la mer.
func face(direction: Vector2) -> void:
	_body.rotation.y = MapSpace.to_yaw(direction.angle())


func show_stockpile(port: Port) -> void:
	for index: int in _crates.size():
		(_crates[index] as Node3D).visible = index < port.stockpile
	var limit: int = _balance.stockpile_limit(port.level)
	var progress: String = "stock plein"
	if port.stockpile < limit:
		progress = "prochaine %s" % Countdown.text(port.production_time_left)
	_label.text = "Cargaisons %d/%d\n%s" % [port.stockpile, limit, progress]
	_label.visible = true
	_goods.show()


## Comme pour les navires, le niveau 1 ne s'affiche pas.
func show_level(level: int) -> void:
	_level_label.visible = level > 1
	_level_label.text = "Niv. %d" % level


func show_construction(port: Port) -> void:
	_build_label.visible = port.is_building()
	_build_label.text = "Navire prêt dans %s" % Countdown.text(port.build_time_left)


func show_selected(is_selected: bool) -> void:
	_ring.visible = is_selected
	_cannon_ring.visible = is_selected
	_repair_ring.visible = is_selected
