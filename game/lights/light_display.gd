class_name LightDisplay
extends Node3D
## Lueur des phares et des feux de port allumés, la nuit. Tous la voient de loin, par-dessus
## le brouillard : c'est le prix de leur lumière.

const COLOR: Color = Color(1.0, 0.7, 0.28, 0.75)
const HEIGHT: float = 9.0
const WIDTH: float = 34.0
const TEXTURE_SIZE: int = 64

var _glows: Dictionary[Vector2, Sprite3D] = {}
var _texture := GradientTexture2D.new()


func _init() -> void:
	var gradient := Gradient.new()
	gradient.set_color(0, Color.WHITE)
	gradient.set_color(1, Color(1.0, 1.0, 1.0, 0.0))
	_texture.gradient = gradient
	_texture.fill = GradientTexture2D.FILL_RADIAL
	_texture.fill_from = Vector2(0.5, 0.5)
	_texture.fill_to = Vector2(1.0, 0.5)
	_texture.width = TEXTURE_SIZE
	_texture.height = TEXTURE_SIZE


func show_view(view: PlayerView) -> void:
	var places: PackedVector2Array = lights_of(view)
	for place: Vector2 in _glows.keys():
		if place not in places:
			_glows[place].queue_free()
			_glows.erase(place)
	for place: Vector2 in places:
		if not _glows.has(place):
			_glows[place] = _add_glow(place)
		_glows[place].modulate = Color(
			COLOR, COLOR.a * DayCycle.night_share(view.balance(), view.time)
		)


## Points de la carte où une lumière brille en ce moment. Aucun de jour.
static func lights_of(view: PlayerView) -> PackedVector2Array:
	var places := PackedVector2Array()
	if DayCycle.night_share(view.balance(), view.time) > 0.0:
		for port: Port in view.ports.values():
			places.append_array(Lighthouse.shining(port))
	return places


func _add_glow(place: Vector2) -> Sprite3D:
	var glow := Sprite3D.new()
	glow.texture = _texture
	glow.pixel_size = WIDTH / TEXTURE_SIZE
	glow.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	glow.no_depth_test = true
	glow.render_priority = 1
	glow.position = MapSpace.to_scene(place) + Vector3.UP * HEIGHT
	add_child(glow)
	return glow
