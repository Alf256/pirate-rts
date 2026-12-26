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
const LIGHT_COLOR: Color = Color(1.0, 0.72, 0.25)
const LIGHT_RADIUS: float = 7.0
## Navire sans joueur.
const NEUTRAL_COLOR: Color = Color("e8d9a8")
const ROUTE_COLOR: Color = Color("33190f")
const ROUTE_DASH: float = 4.0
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
const SOLDIERS_RADIUS: float = 1.8
const WRECK_SIZE: float = 3.5
## Relique à rapporter : une croix d'or.
const RELIC_COLOR: Color = Color(1.0, 0.83, 0.3)
const RELIC_SIZE: float = 5.0
const OUTLINE: float = 1.0
## Le cercle d'une attaque se resserre plusieurs fois sur elle.
const ALERT_COLOR: Color = Color("ff3b2e")
const ALERT_TIME: float = 6.0
const ALERT_PULSE: float = 1.0
const ALERT_RADIUS: float = 22.0
const DEPOSIT_OUTLINE_WIDTH: float = 0.5

var _view: PlayerView
var _map: SeaMap
var _camera: MatchCamera
var _fog: FogDisplay
## De la carte vers ce contrôle.
var _from_map: Transform2D
var _camera_area: Rect2
var _is_dragging: bool = false
var _alert_place: Vector2
var _alert_left: float = 0.0

@onready var _terrain: MinimapTerrain = $Terrain


func setup(map: SeaMap, camera: MatchCamera, fog: FogDisplay) -> void:
	_map = map
	_camera = camera
	_fog = fog
	resized.connect(_refit)
	_camera.turned.connect(_refit.unbind(1))
	_refit()


func show_view(view: PlayerView) -> void:
	_view = view
	_terrain.show_seen(_fog)
	queue_redraw()


func show_alert(place: Vector2) -> void:
	_alert_place = place
	_alert_left = ALERT_TIME


func is_alerting() -> bool:
	return _alert_left > 0.0


## Endroit de ce contrôle où se trouve un point de la carte.
func position_of(point: Vector2) -> Vector2:
	return _from_map * point


func _process(delta: float) -> void:
	if is_alerting():
		_alert_left -= delta
		queue_redraw()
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
		if not _fog.is_known(deposit.position):
			continue
		var square: Rect2 = _square(deposit.position, DEPOSIT_SIZE)
		draw_rect(square.grow(DEPOSIT_OUTLINE_WIDTH), DEPOSIT_OUTLINE)
		draw_rect(square, DEPOSIT_COLORS[deposit.goods])
	if _view != null:
		_draw_view()
	if is_alerting():
		var share: float = fmod(_alert_left, ALERT_PULSE) / ALERT_PULSE
		draw_arc(
			position_of(_alert_place), lerpf(4.0, ALERT_RADIUS, share), 0.0, TAU, 32, ALERT_COLOR, 2.0, true
		)
	var corners: PackedVector2Array = _from_map * MinimapTerrain.corners_of(_map.bounds)
	corners.append(corners[0])
	draw_polyline(corners, BORDER_COLOR, BORDER_WIDTH, true)
	var to_minimap: Transform2D = _from_map * _camera.screen_from_map().affine_inverse()
	draw_rect(to_minimap * _camera_area, CAMERA_COLOR, false, 1.5)


func _draw_view() -> void:
	draw_set_transform_matrix(_from_map)
	for storm: Storm in _view.storms.values():
		draw_colored_polygon(
			storm.outline(STORM_POINTS), Color(STORM_COLOR, STORM_COLOR.a * storm.strength)
		)
	draw_set_transform_matrix(Transform2D.IDENTITY)
	# Une lumière se voit de loin la nuit, même là où l'on n'est jamais allé.
	for place: Vector2 in LightDisplay.lights_of(_view):
		for share: float in [1.0, 0.6]:
			draw_circle(position_of(place), LIGHT_RADIUS * share, Color(LIGHT_COLOR, 0.35))
	for route: PackedVector2Array in SeaRoute.routes_of(_view):
		var points: PackedVector2Array = _from_map * route
		for index: int in points.size() - 1:
			draw_dashed_line(points[index], points[index + 1], ROUTE_COLOR, 1.5, ROUTE_DASH, true, true)
	for port: Port in _view.ports.values():
		if not _fog.is_known(port.position):
			continue
		var square: Rect2 = _square(port.position, PORT_SIZE)
		draw_rect(square.grow(OUTLINE), _outline_color(port.owner_id))
		draw_rect(square, _faction_color(port.owner_id))
	for unit: Soldiers in _view.soldiers.values():
		if not unit.is_aboard():
			var place: Vector2 = position_of(unit.position)
			draw_circle(place, SOLDIERS_RADIUS + OUTLINE, _outline_color(unit.owner_id))
			draw_circle(place, SOLDIERS_RADIUS, _faction_color(unit.owner_id))
	for wreck: Wreck in _view.wrecks.values():
		# Une croix, sous les navires.
		for arm: Vector2 in [Vector2.ONE, Vector2(1.0, -1.0)]:
			var place: Vector2 = position_of(wreck.position)
			for width: float in [4.0, 2.0]:
				draw_line(
					place - arm * WRECK_SIZE, place + arm * WRECK_SIZE,
					Color.BLACK if width > 2.0 else _outline_color(wreck.owner_id), width, true
				)
	_draw_relic()
	for ship: Ship in _view.ships.values():
		var center: Vector2 = position_of(ship.position)
		draw_circle(center, SHIP_RADIUS + OUTLINE, _outline_color(ship.owner_id))
		draw_circle(center, SHIP_RADIUS, _faction_color(ship.owner_id))


func _square(point: Vector2, side: float) -> Rect2:
	return Rect2(position_of(point) - Vector2.ONE * side / 2.0, Vector2.ONE * side)


func _faction_color(player_id: int) -> Color:
	return FactionColors.HULL[_view.faction_of(player_id)]


func _outline_color(player_id: int) -> Color:
	if Neutral.is_neutral(player_id):
		return NEUTRAL_COLOR
	return OWN_COLOR if player_id == _view.player_id else ENEMY_COLOR


func _refit() -> void:
	_from_map = _fit(_map.bounds)
	_terrain.show_map(_map)
	_terrain.transform = _from_map
	queue_redraw()


## Place toute la carte dans ce contrôle, vue sous l'angle de la caméra. Son échelle est
## celle de la vue au nord, où la carte prend le plus de place : elle ne change pas quand
## la vue tourne.
func _fit(bounds: Rect2) -> Transform2D:
	var on_screen: Transform2D = MatchCamera.screen_at(0.0)
	var area := Rect2(on_screen * bounds.get_center(), Vector2.ZERO)
	for corner: Vector2 in MinimapTerrain.corners_of(bounds):
		area = area.expand(on_screen * corner)
	var room: Vector2 = size - Vector2.ONE * 2.0 * BORDER_WIDTH
	var ratio: float = minf(room.x / area.size.x, room.y / area.size.y)
	on_screen = _camera.screen_from_map()
	return Transform2D(
		0.0, Vector2.ONE * ratio, 0.0, size / 2.0 - on_screen * bounds.get_center() * ratio
	) * on_screen


## Là où elle attend, ou sur l'unité qui la porte.
func _draw_relic() -> void:
	if _view.relic == null:
		return
	var place: Vector2 = position_of(_view.relic.position)
	for width: float in [5.0, 2.5]:
		var color: Color = Color.BLACK if width > 3.0 else RELIC_COLOR
		var edge: float = 1.0 if width > 3.0 else 0.0
		draw_line(
			place - Vector2(0.0, RELIC_SIZE + edge), place + Vector2(0.0, RELIC_SIZE + edge),
			color, width, true
		)
		draw_line(
			place + Vector2(-RELIC_SIZE * 0.7 - edge, -RELIC_SIZE * 0.35),
			place + Vector2(RELIC_SIZE * 0.7 + edge, -RELIC_SIZE * 0.35), color, width, true
		)
