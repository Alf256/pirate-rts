class_name Minimap
extends Control
## Carte réduite, dans une montre aux couleurs de la faction jouée. C'est une boussole : son
## haut est toujours celui de l'écran, la carte et les points cardinaux tournent avec la vue,
## et l'aiguille montre où le vent pousse. Clic gauche ou glisser : la caméra va à cet
## endroit. Clic droit : les navires sélectionnés s'y rendent.

signal looked_at(point: Vector2)
signal destination_chosen(point: Vector2)

const FRAMES: Dictionary[int, String] = {
	Faction.FRENCH: "french",
	Faction.SPANISH: "spanish",
	Faction.PIRATE: "pirate",
	Faction.ISLANDER: "islander",
}
const PIECE_PATH: String = "res://assets/hud/minimap/%s_%s.webp"
## Mesures de la montre, en rayons de son boîtier (`tools/models/watch.py`), et ce rayon en
## part du côté de ce contrôle.
const UNIT: float = 1.0 / 2.5
const MIDDLE: Vector2 = Vector2(0.5, 1.44 * UNIT)
const HOLE: float = 0.735 * UNIT
const RIM: float = 1.045 * UNIT
const RING_SIDE: float = 2.0 * UNIT
const HAND_SIDE: float = 1.5 * UNIT
const CARDINAL_SIDE: float = 0.2 * UNIT
const CARDINAL_PLACE: float = 0.808 * UNIT
## Cadran du jour et de la nuit, accroché au boîtier.
const DIAL_SIDE: float = 0.56 * UNIT
const DIAL_PLACE: Vector2 = Vector2(-0.8904, -0.6957) * UNIT
## Où est chaque pastille sur la carte.
const CARDINALS: Dictionary[String, Vector2] = {
	"n": Vector2.UP, "e": Vector2.RIGHT, "s": Vector2.DOWN, "o": Vector2.LEFT,
}
const WIND_HELP: String = (
	"L'aiguille montre où le vent pousse les navires.\n"
	+ "Dans ce sens : %d %% plus vite. En face : %d %% plus lent.\n"
	+ "Il tourne dans %d s.\n"
	+ "Glissez avec le clic molette pour tourner la vue, N pour la remettre droite."
)
## Part de l'écart que l'aiguille rattrape en une seconde.
const HAND_SPEED: float = 4.0
## Part de la demi-diagonale de la carte qui se voit : le reste, quatre bouts de mer, passe
## sous le cadre pour que la carte soit plus grande.
const SHOWN: float = 0.875
## Un navire dans un de ces bouts se montre au bord du cercle.
const EDGE: float = 5.0
const CAMERA_COLOR: Color = Color(1.0, 1.0, 1.0, 0.9)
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
## Épave à explorer.
const DERELICT_COLOR: Color = Color("6b3f1d")
const DERELICT_SIZE: float = 3.0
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
var _camera_yaw: float = 0.0
var _is_dragging: bool = false
var _faction: int = -1
var _hand: Texture2D
## Cap du vent montré par l'aiguille, sur la carte.
var _wind_heading: float = 0.0
var _alert_place: Vector2
var _alert_left: float = 0.0

@onready var _terrain: MinimapTerrain = $Terrain
@onready var _case: TextureRect = $Case
@onready var _ring: TextureRect = $Ring
@onready var _dial: DayDial = $DayDial
@onready var _cardinals: Dictionary[String, TextureRect] = {
	"n": $North, "e": $East, "s": $South, "o": $West,
}


func setup(map: SeaMap, camera: MatchCamera, fog: FogDisplay) -> void:
	_map = map
	_camera = camera
	_fog = fog
	_camera_yaw = camera.yaw()
	resized.connect(_refit)
	_refit()


func show_view(view: PlayerView) -> void:
	if _view == null:
		_wind_heading = view.wind.heading
	_view = view
	_dress(view.faction_of(view.player_id))
	_terrain.show_seen(_fog)
	_dial.show_view(view)
	queue_redraw()


func show_alert(place: Vector2) -> void:
	_alert_place = place
	_alert_left = ALERT_TIME


func is_alerting() -> bool:
	return _alert_left > 0.0


## Sens de l'aiguille du vent, et du nord, à l'écran.
func wind_way() -> Vector2:
	return _from_map.basis_xform(Vector2.from_angle(_wind_heading)).normalized()


func north() -> Vector2:
	return _from_map.basis_xform(Vector2.UP).normalized()


## Endroit de ce contrôle où se trouve un point de la carte.
func position_of(point: Vector2) -> Vector2:
	return _from_map * point


## Le même endroit, ramené au bord du cercle si le cadre le cache.
func marker_of(point: Vector2) -> Vector2:
	var middle: Vector2 = size * MIDDLE
	return middle + (position_of(point) - middle).limit_length(size.x * HOLE - EDGE)


func _process(delta: float) -> void:
	if is_alerting():
		_alert_left -= delta
		queue_redraw()
	if _view != null and not is_equal_approx(_wind_heading, _view.wind.heading):
		_wind_heading = lerp_angle(_wind_heading, _view.wind.heading, minf(HAND_SPEED * delta, 1.0))
		queue_redraw()
	if _camera.yaw() != _camera_yaw:
		_camera_yaw = _camera.yaw()
		_refit()
	var area: Rect2 = _camera.visible_area()
	if area != _camera_area:
		_camera_area = area
		queue_redraw()


## Le boîtier répond du vent ; la carte reste libre de toute bulle.
func _get_tooltip(at: Vector2) -> String:
	if _view == null or _is_in_hole(at):
		return ""
	var share: int = roundi(_view.balance().wind_effect * 100.0)
	return WIND_HELP % [share, share, ceili(_view.wind.time_left)]


## Autour du cadre rond, les clics passent à la mer.
func _has_point(point: Vector2) -> bool:
	return point.distance_to(size * MIDDLE) <= size.x * RIM


func _gui_input(event: InputEvent) -> void:
	var mouse := event as InputEventMouse
	if mouse == null:
		return
	var point: Vector2 = (_from_map.affine_inverse() * mouse.position).clamp(
		_map.bounds.position, _map.bounds.end
	)
	var click := event as InputEventMouseButton
	if click != null and click.pressed and not _is_in_hole(mouse.position):
		return
	if click == null:
		if _is_dragging:
			looked_at.emit(point)
	elif click.button_index == MOUSE_BUTTON_LEFT:
		_is_dragging = click.pressed
		if click.pressed:
			looked_at.emit(point)
	elif click.button_index == MOUSE_BUTTON_RIGHT and click.pressed:
		destination_chosen.emit(point)


## Le cadre lui-même ne commande rien.
func _is_in_hole(point: Vector2) -> bool:
	return point.distance_to(size * MIDDLE) <= size.x * HOLE


func _draw() -> void:
	_draw_hand()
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
			marker_of(_alert_place), lerpf(4.0, ALERT_RADIUS, share), 0.0, TAU, 32, ALERT_COLOR, 2.0, true
		)
	var view_corners: PackedVector2Array = (
		_from_map * _camera.screen_from_map().affine_inverse()
		* MinimapTerrain.corners_of(_camera_area)
	)
	view_corners.append(view_corners[0])
	draw_polyline(view_corners, CAMERA_COLOR, 1.5, true)


## L'aiguille tourne sous les navires et les ports, qu'elle ne cache donc pas.
func _draw_hand() -> void:
	if _hand == null:
		return
	var side: float = size.x * HAND_SIDE
	draw_set_transform(size * MIDDLE, wind_way().angle())
	draw_texture_rect(_hand, Rect2(-side / 2.0, -side / 2.0, side, side), false)
	draw_set_transform(Vector2.ZERO)


func _draw_view() -> void:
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
	for derelict: Derelict in _view.derelicts.values():
		# Un losange brun cerclé d'or, sous les navires.
		for edge: float in [OUTLINE + DERELICT_SIZE, DERELICT_SIZE]:
			var middle: Vector2 = marker_of(derelict.position)
			draw_colored_polygon(PackedVector2Array([
				middle + Vector2(0, -edge), middle + Vector2(edge, 0), middle + Vector2(0, edge),
				middle + Vector2(-edge, 0),
			]), RELIC_COLOR if edge > DERELICT_SIZE else DERELICT_COLOR)
	for wreck: Wreck in _view.wrecks.values():
		# Une croix, sous les navires.
		for arm: Vector2 in [Vector2.ONE, Vector2(1.0, -1.0)]:
			var place: Vector2 = marker_of(wreck.position)
			for width: float in [4.0, 2.0]:
				draw_line(
					place - arm * WRECK_SIZE, place + arm * WRECK_SIZE,
					Color.BLACK if width > 2.0 else _outline_color(wreck.owner_id), width, true
				)
	_draw_relic()
	for ship: Ship in _view.ships.values():
		var center: Vector2 = marker_of(ship.position)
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
	_put(_dial, size * MIDDLE + DIAL_PLACE * size.x, size.x * DIAL_SIDE)
	_turn_ring()
	queue_redraw()


func _dress(faction: int) -> void:
	if faction == _faction:
		return
	_faction = faction
	_case.texture = _piece("case")
	_ring.texture = _piece("ring")
	_hand = _piece("hand")
	_dial.dress(_piece("dial"))
	for point: String in _cardinals:
		_cardinals[point].texture = _piece(point)


func _piece(piece: String) -> Texture2D:
	return load(PIECE_PATH % [FRAMES.get(_faction, FRAMES[Faction.FRENCH]), piece])


## Les lettres font le tour avec la lunette, mais restent droites.
func _turn_ring() -> void:
	var middle: Vector2 = size * MIDDLE
	_put(_ring, middle, size.x * RING_SIDE)
	_ring.rotation = north().angle() + PI / 2.0
	for point: String in _cardinals:
		var way: Vector2 = _from_map.basis_xform(CARDINALS[point]).normalized()
		_put(_cardinals[point], middle + way * size.x * CARDINAL_PLACE, size.x * CARDINAL_SIDE)


func _put(piece: Control, middle: Vector2, side: float) -> void:
	piece.size = Vector2.ONE * side
	piece.pivot_offset = piece.size / 2.0
	piece.position = middle - piece.size / 2.0


## Place la carte dans le cercle évidé, vue d'en haut et tournée comme l'écran.
func _fit(bounds: Rect2) -> Transform2D:
	var ratio: float = size.x * HOLE / (bounds.size.length() / 2.0 * SHOWN)
	var turned: Transform2D = MatchCamera.flat_at(_camera_yaw).scaled(Vector2.ONE * ratio)
	return turned.translated(size * MIDDLE - turned * bounds.get_center())


## Là où elle attend, ou sur l'unité qui la porte.
func _draw_relic() -> void:
	if _view.relic == null:
		return
	var place: Vector2 = marker_of(_view.relic.position)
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
