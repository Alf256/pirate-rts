class_name MapDisplay
extends Node3D
## Affiche la géographie : îles, emplacements de ports, bord Europe et limites.

const PORT_SITE_SCENE: PackedScene = preload("res://game/map/port_site_node.tscn")
## Largeur de la zone sombre au-delà de la carte.
const OUTSIDE_WIDTH: float = 1000.0
const EUROPE_LABEL_SPACING: float = 200.0

@onready var _islands: Node3D = $Islands
@onready var _port_sites: Node3D = $PortSites
@onready var _europe: Node3D = $Europe
@onready var _europe_band: MeshInstance3D = $Europe/Band
@onready var _europe_label: Label3D = $Europe/Label
@onready var _outside: Node3D = $Outside


func show_map(map: SeaMap) -> void:
	for index: int in map.islands.size():
		var island := MeshInstance3D.new()
		island.mesh = IslandMesh.build(map.islands[index], index)
		_islands.add_child(island)
	for site: Vector2 in map.port_sites:
		var node: Node3D = PORT_SITE_SCENE.instantiate()
		node.position = MapSpace.to_scene(site)
		_port_sites.add_child(node)
	_place_europe(map)
	_place_outside(map.bounds)


func _place_europe(map: SeaMap) -> void:
	var width: float = Balance.new().europe_edge_width
	_europe_band.scale = Vector3(width, 1.0, map.bounds.size.y)
	_europe_band.position = MapSpace.to_scene(
		Vector2(map.europe_edge_x() - width / 2.0, map.bounds.get_center().y)
	) + Vector3.UP * 0.3
	var count: int = floori(map.bounds.size.y / EUROPE_LABEL_SPACING)
	for index: int in count:
		var label: Label3D = _europe_label.duplicate()
		label.visible = true
		label.position = Vector3(
			map.europe_edge_x() - width / 2.0,
			label.position.y,
			map.bounds.position.y + (index + 0.5) * map.bounds.size.y / count
		)
		_europe.add_child(label)


## Quatre bandes sombres autour de la carte.
func _place_outside(bounds: Rect2) -> void:
	var outer: Rect2 = bounds.grow(OUTSIDE_WIDTH)
	var bands: Array[Rect2] = [
		Rect2(outer.position, Vector2(outer.size.x, OUTSIDE_WIDTH)),
		Rect2(outer.position.x, bounds.end.y, outer.size.x, OUTSIDE_WIDTH),
		Rect2(outer.position.x, bounds.position.y, OUTSIDE_WIDTH, bounds.size.y),
		Rect2(bounds.end.x, bounds.position.y, OUTSIDE_WIDTH, bounds.size.y),
	]
	for index: int in bands.size():
		var band: MeshInstance3D = _outside.get_child(index)
		band.scale = Vector3(bands[index].size.x, 1.0, bands[index].size.y)
		band.position = MapSpace.to_scene(bands[index].get_center()) + Vector3.UP * 0.2
