class_name Minimap
extends Control
## Carte réduite, tournée comme la caméra. Clic gauche ou glisser : la caméra va à
## cet endroit. Clic droit : les navires sélectionnés s'y rendent.

signal looked_at(point: Vector2)
signal destination_chosen(point: Vector2)

const BORDER_WIDTH: float = 2.0
const BORDER_COLOR: Color = Color("c79a4b")
const CAMERA_COLOR: Color = Color(1.0, 1.0, 1.0, 0.9)
const STORM_POINTS: int = 32
const STORM_COLOR: Color = Color(0.75, 0.8, 0.86, 0.4)
const OWN_COLOR: Color = Color.WHITE
const ENEMY_COLOR: Color = Color("e5483b")
const DEPOSIT_OUTLINE: Color = Color(0.0, 0.0, 0.0, 0.8)
const DEPOSIT_COLORS: Dictionary[int, Color] = {
	Goods.WOOD: Color("7be04a"),
	Goods.FOOD: Color("ff9ad5"),
	Goods.STONE: Color("9fb4c8"),
	Goods.SPICES: Color("ff6b4a"),
	Goods.GOLD: Color("ffc400"),
	Goods.FURS: Color("f3e3cf"),
}
const DEPOSIT_SIZE: float = 3.0
const PORT_SIZE: float = 7.0
const SHIP_RADIUS: float = 2.5
const OUTLINE: float = 1.0
const DEPOSIT_OUTLINE_WIDTH: float = 0.5

var _view: PlayerView
var _map: SeaMap
var _camera: MatchCamera
var _fog: FogDisplay
## De la carte vers ce contrôle.
var _from_map: Transform2D
var _camera_area: Rect2
var _is_dragging: bool = false

@onready var _terrain: MinimapTerrain = $Terrain


func setup(map: SeaMap, camera: MatchCamera, fog: FogDisplay) -> void:
	_map = map
	_camera = camera
	_fog = fog
	resized.connect(_refit)
	_refit()


func show_view(view: PlayerView) -> void:
	_view = view
	_terrain.show_seen(_fog.sources())
	queue_redraw()


## Endroit de ce contrôle où se trouve un point de la carte.
func position_of(point: Vector2) -> Vector2:
	return _from_map * point


func _process(_delta: float) -> void:
	var area: Rect2 = _camera.visible_area()
	if area != _camera_area:
		_camera_area = area
		queue_redraw()


## Autour du losange, les clics passent à la mer.
func _has_point(point: Vector2) -> bool:
	return _map.bounds.has_point(_from_map.affine_inverse() * point)


func _gui_input(event: InputEvent) -> void:
	var mouse := event as InputEventMouse
	if mouse == null:
		return
	var point: Vector2 = _from_map.affine_inverse() * mouse.position
	var click := event as InputEventMouseButton
	if click == null:
		if _is_dragging:
			looked_at.emit(point)
	elif click.button_index == MOUSE_BUTTON_LEFT:
		_is_dragging = click.pressed
		if click.pressed:
			looked_at.emit(point)
	elif click.button_index == MOUSE_BUTTON_RIGHT and click.pressed:
		destination_chosen.emit(point)


func _draw() -> void:
	for deposit: Deposit in _map.deposits:
		var square: Rect2 = _square(deposit.position, DEPOSIT_SIZE)
		draw_rect(square.grow(DEPOSIT_OUTLINE_WIDTH), DEPOSIT_OUTLINE)
		draw_rect(square, DEPOSIT_COLORS[deposit.goods])
	if _view != null:
		_draw_view()
	var corners: PackedVector2Array = _from_map * MinimapTerrain.corners_of(_map.bounds)
	corners.append(corners[0])
	draw_polyline(corners, BORDER_COLOR, BORDER_WIDTH, true)
	var to_minimap: Transform2D = _from_map * MatchCamera.screen_from_map().affine_inverse()
	draw_rect(to_minimap * _camera_area, CAMERA_COLOR, false, 1.5)


func _draw_view() -> void:
	draw_set_transform_matrix(_from_map)
	for storm: Storm in _view.storms.values():
		draw_colored_polygon(
			storm.outline(STORM_POINTS), Color(STORM_COLOR, STORM_COLOR.a * storm.strength)
		)
	draw_set_transform_matrix(Transform2D.IDENTITY)
	for port: Port in _view.ports.values():
		var square: Rect2 = _square(port.position, PORT_SIZE)
		draw_rect(square.grow(OUTLINE), _outline_color(port.owner_id))
		draw_rect(square, _faction_color(port.owner_id))
	for ship: Ship in _view.ships.values():
		var center: Vector2 = position_of(ship.position)
		draw_circle(center, SHIP_RADIUS + OUTLINE, _outline_color(ship.owner_id))
		draw_circle(center, SHIP_RADIUS, _faction_color(ship.owner_id))


func _square(point: Vector2, side: float) -> Rect2:
	return Rect2(position_of(point) - Vector2.ONE * side / 2.0, Vector2.ONE * side)


func _faction_color(player_id: int) -> Color:
	return FactionColors.HULL[_view.players[player_id].faction]


func _outline_color(player_id: int) -> Color:
	return OWN_COLOR if player_id == _view.player_id else ENEMY_COLOR


func _refit() -> void:
	_from_map = _fit(_map.bounds)
	_terrain.show_map(_map, _from_map)
	queue_redraw()


## Place toute la carte dans ce contrôle, vue sous l'angle de la caméra.
func _fit(bounds: Rect2) -> Transform2D:
	var on_screen: Transform2D = MatchCamera.screen_from_map()
	var area := Rect2(on_screen * bounds.get_center(), Vector2.ZERO)
	for corner: Vector2 in MinimapTerrain.corners_of(bounds):
		area = area.expand(on_screen * corner)
	var room: Vector2 = size - Vector2.ONE * 2.0 * BORDER_WIDTH
	var ratio: float = minf(room.x / area.size.x, room.y / area.size.y)
	var centered := Transform2D(0.0, Vector2.ONE * ratio, 0.0, size / 2.0 - area.get_center() * ratio)
	return centered * on_screen
