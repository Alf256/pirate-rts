class_name MinimapTerrain
extends Node2D
## Mer et îles de la minimap, sous la même carte au trésor que la partie. Redessinées
## seulement au départ : quand la vue tourne, seule leur transformation change. Le brouillard suit les navires par son shader.

const SEA_COLOR: Color = Color("2391a6")
const BEACH_COLOR: Color = Color("ecd49a")
const LAND_COLOR: Color = Color("86a847")
const BEACH_WIDTH: float = 18.0
## La mer et les côtes continuent hors de la carte, jusque sous le cadre rond.
const POINTS: int = 64

var _map: SeaMap


static func corners_of(rect: Rect2) -> PackedVector2Array:
	return [
		rect.position,
		Vector2(rect.end.x, rect.position.y),
		rect.end,
		Vector2(rect.position.x, rect.end.y),
	]


func show_map(map: SeaMap) -> void:
	if map != _map:
		_map = map
		queue_redraw()


func show_seen(fog: FogDisplay) -> void:
	var veil := material as ShaderMaterial
	fog.show_on(veil)
	if _map != null:
		veil.set_shader_parameter(&"low", _map.bounds.position)
		veil.set_shader_parameter(&"high", _map.bounds.end)


func _draw() -> void:
	if _map == null:
		return
	var middle: Vector2 = _map.bounds.get_center()
	var radius: float = _map.bounds.size.length() / 2.0
	var sea: PackedVector2Array = []
	for step: int in POINTS:
		sea.append(middle + Vector2.from_angle(TAU * step / POINTS) * radius)
	_draw_area(sea, SEA_COLOR)
	for island: PackedVector2Array in _map.islands:
		for beach: PackedVector2Array in Geometry2D.intersect_polygons(island, sea):
			_draw_area(beach, BEACH_COLOR)
		for land: PackedVector2Array in Geometry2D.offset_polygon(island, -BEACH_WIDTH):
			for visible_land: PackedVector2Array in Geometry2D.intersect_polygons(land, sea):
				_draw_area(visible_land, LAND_COLOR)


## Le shader lit dans les UV le point de la carte, pour y poser le voile.
func _draw_area(area: PackedVector2Array, color: Color) -> void:
	draw_colored_polygon(area, color, area)
