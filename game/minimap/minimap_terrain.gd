class_name MinimapTerrain
extends Control
## Mer et îles de la minimap, assombries là où le joueur ne voit pas. Redessinées
## seulement au départ ; le voile suit les navires par son shader.

const SEA_COLOR: Color = Color("2391a6")
const BEACH_COLOR: Color = Color("ecd49a")
const LAND_COLOR: Color = Color("86a847")
const BEACH_WIDTH: float = 10.0

var _map: SeaMap
var _from_map: Transform2D


static func corners_of(rect: Rect2) -> PackedVector2Array:
	return [
		rect.position,
		Vector2(rect.end.x, rect.position.y),
		rect.end,
		Vector2(rect.position.x, rect.end.y),
	]


func show_map(map: SeaMap, from_map: Transform2D) -> void:
	_map = map
	_from_map = from_map
	queue_redraw()


## Position et portée de vue de chaque navire et port du joueur.
func show_seen(sources: PackedVector3Array) -> void:
	FogDisplay.show_sources(material as ShaderMaterial, sources)


func _draw() -> void:
	if _map == null:
		return
	draw_set_transform_matrix(_from_map)
	var sea: PackedVector2Array = corners_of(_map.bounds)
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
