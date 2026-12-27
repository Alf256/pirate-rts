class_name TowerArcs
extends Node3D
## Arcs au sol d'une Tour dont le menu est ouvert : ceux de ses canons, et en vert ceux que
## lui donnera son prochain niveau.

const COMING_COLOR: Color = Color(0.5, 1.0, 0.5, 0.8)

var _map: SeaMap
var _ground: Callable
var _guns := GunArcs.new()
var _coming := GunArcs.new()


func setup(map: SeaMap, ground: Callable) -> void:
	_map = map
	_ground = ground


func _ready() -> void:
	add_child(_guns)
	add_child(_coming)
	hide()


## `level` : 0 pour une Tour en chantier. Aucune Tour si `level` est négatif.
func show_tower(balance: Balance, place: Vector2, turn: int, level: int) -> void:
	visible = level >= 0
	if not visible:
		return
	var front: float = Doorway.heading_of(_map, Building.TOWER, place, turn)
	var next: int = mini(level + 1, Balance.MAX_LEVEL)
	var guns: Array[PortGun] = PortGun.on(
		Building.TOWER, place, front, next, balance.tower_cannons[next - 1]
	)
	var count: int = balance.tower_cannons[level - 1] if level > 0 else 0
	_guns.show_guns(guns.slice(0, count), balance, _ground, PortNode.CANNON_COLOR)
	_coming.show_guns(guns.slice(count), balance, _ground, COMING_COLOR)
